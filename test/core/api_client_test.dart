import 'dart:convert';

import 'package:fliq/core/error/api_exception.dart';
import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/network/api_client.dart';
import 'package:fliq/core/network/session_store.dart';
import 'package:fliq/core/network/session_tokens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  SessionTokens tokens(String access, {Duration expiresIn = const Duration(hours: 1)}) =>
      SessionTokens(accessToken: access, refreshToken: 'refresh-$access', expiresAt: DateTime.now().add(expiresIn));

  test('sends the access token and reads the body', () async {
    final client = ApiClient(
      http: MockClient((request) async {
        expect(request.headers['Authorization'], 'Bearer a1');
        return http.Response(jsonEncode({'usd': '1.00'}), 200);
      }),
      sessions: MemorySessionStore(tokens('a1')),
      baseUrl: 'https://api.test',
    );

    expect(await client.get('/balance'), {'usd': '1.00'});
  });

  test('renews once on a 401 and retries with the new token', () async {
    final sessions = MemorySessionStore(tokens('old'));
    var refreshes = 0;
    final client = ApiClient(
      http: MockClient((request) async {
        if (request.url.path == '/auth/refresh') {
          refreshes++;
          return http.Response(jsonEncode({'access_token': 'new', 'refresh_token': 'r2', 'expires_in': 3600}), 200);
        }
        final auth = request.headers['Authorization'];
        return auth == 'Bearer new' ? http.Response('{"ok":true}', 200) : http.Response('', 401);
      }),
      sessions: sessions,
      baseUrl: 'https://api.test',
    );

    expect(await client.get('/me'), {'ok': true});
    expect(refreshes, 1);
    expect((await sessions.read())!.accessToken, 'new');
  });

  test('a refused refresh ends the session', () async {
    final sessions = MemorySessionStore(tokens('old'));
    final client = ApiClient(
      http: MockClient((_) async => http.Response('', 401)),
      sessions: sessions,
      baseUrl: 'https://api.test',
    );
    final signedOut = expectLater(client.signedOut, emits(null));

    await expectLater(
      client.get('/me'),
      throwsA(isA<ApiException>().having((error) => error.failure, 'failure', isA<SignedOutFailure>())),
    );
    await signedOut;
    expect(await sessions.read(), isNull);
  });

  test('turns the error body into a server failure', () async {
    final client = ApiClient(
      http: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'error': {'code': 'not_found', 'message': 'No such person.'},
          }),
          404,
        ),
      ),
      sessions: MemorySessionStore(tokens('a1')),
      baseUrl: 'https://api.test',
    );

    await expectLater(
      client.get('/people/x'),
      throwsA(
        isA<ApiException>().having(
          (error) => error.failure,
          'failure',
          const ServerFailure('No such person.', status: 404, code: 'not_found'),
        ),
      ),
    );
  });

  test('a dropped connection is an offline failure', () async {
    final client = ApiClient(
      http: MockClient((_) async => throw http.ClientException('down')),
      sessions: MemorySessionStore(tokens('a1')),
      baseUrl: 'https://api.test',
    );

    await expectLater(
      client.get('/balance'),
      throwsA(isA<ApiException>().having((error) => error.failure, 'failure', isA<OfflineFailure>())),
    );
  });
}
