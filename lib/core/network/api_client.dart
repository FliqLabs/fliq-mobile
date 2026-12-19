import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/env.dart';
import '../error/api_exception.dart';
import '../error/failure.dart';
import 'session_store.dart';
import 'session_tokens.dart';

typedef Json = Map<String, dynamic>;

final class ApiClient {
  ApiClient({required this._http, required this._sessions, this._baseUrl = Env.apiBaseUrl});

  static const _renewalMargin = Duration(seconds: 60);

  final http.Client _http;
  final SessionStore _sessions;
  final String _baseUrl;
  final _signedOut = StreamController<void>.broadcast();
  Future<bool>? _renewing;

  Stream<void> get signedOut => _signedOut.stream;

  Future<bool> get hasSession async => await _sessions.read() != null;

  Future<Json> get(String path, {Map<String, String>? query, bool auth = true}) =>
      _send('GET', path, query: query, auth: auth);

  Future<Json> post(String path, {Object? body, bool auth = true, Map<String, String>? headers}) =>
      _send('POST', path, body: body, auth: auth, headers: headers);

  Future<Json> patch(String path, {Object? body}) => _send('PATCH', path, body: body, auth: true);

  Future<Json> put(String path, {Object? body}) => _send('PUT', path, body: body, auth: true);

  Future<Json> delete(String path) => _send('DELETE', path, auth: true);

  Future<void> startSession(Json session) => _sessions.save(SessionTokens.fromSession(session));

  Future<void> endSession() => _sessions.clear();

  Future<Json> _send(
    String method,
    String path, {
    Object? body,
    Map<String, String>? query,
    Map<String, String>? headers,
    required bool auth,
    bool isRetry = false,
  }) async {
    final tokens = auth ? await _freshTokens() : null;
    if (auth && tokens == null) throw const ApiException(SignedOutFailure());

    final request = http.Request(method, Uri.parse('$_baseUrl$path').replace(queryParameters: query))
      ..headers['Accept'] = 'application/json'
      ..headers['X-Device-Name'] = 'Android'
      ..headers.addAll(headers ?? const {});
    if (tokens != null) request.headers['Authorization'] = 'Bearer ${tokens.accessToken}';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    final response = await _execute(request);

    if (response.statusCode == 401 && tokens != null && !isRetry) {
      if (await _renew(tokens)) {
        return _send(method, path, body: body, query: query, headers: headers, auth: auth, isRetry: true);
      }
      throw const ApiException(SignedOutFailure());
    }
    if (response.statusCode >= 400) throw ApiException(_failureFrom(response));
    if (response.body.trim().isEmpty) return const {};
    final decoded = jsonDecode(response.body);
    return decoded is Json ? decoded : {'items': decoded};
  }

  Future<http.Response> _execute(http.Request request) async {
    try {
      return await http.Response.fromStream(await _http.send(request)).timeout(Env.requestTimeout);
    } on Exception {
      throw const ApiException(OfflineFailure());
    }
  }

  Failure _failureFrom(http.Response response) {
    try {
      final error = (jsonDecode(response.body) as Json)['error'] as Json;
      return ServerFailure(error['message'] as String, status: response.statusCode, code: error['code'] as String?);
    } on Object {
      return ServerFailure('Something went wrong. Try again.', status: response.statusCode);
    }
  }

  Future<SessionTokens?> _freshTokens() async {
    final tokens = await _sessions.read();
    if (tokens == null || !tokens.expiresWithin(_renewalMargin)) return tokens;
    return await _renew(tokens) ? _sessions.read() : null;
  }

  Future<bool> _renew(SessionTokens used) => _renewing ??= _renewOnce(used).whenComplete(() => _renewing = null);

  Future<bool> _renewOnce(SessionTokens used) async {
    final current = await _sessions.read();
    if (current == null) return false;
    if (current.accessToken != used.accessToken && !current.expiresWithin(_renewalMargin)) return true;
    try {
      await startSession(
        await _send('POST', '/auth/refresh', body: {'refresh_token': current.refreshToken}, auth: false),
      );
      return true;
    } on ApiException catch (error) {
      if (error.status == 401) {
        await _sessions.clear();
        _signedOut.add(null);
      }
      return false;
    }
  }
}
