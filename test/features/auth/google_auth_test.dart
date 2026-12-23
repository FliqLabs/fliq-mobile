import 'dart:convert';

import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/network/api_client.dart';
import 'package:fliq/core/network/session_store.dart';
import 'package:fliq/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:fliq/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:fliq/features/auth/domain/entities/user.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const publicKey = '0394e549c71fa99dd5cf752fba623090be314949b74e4cdf7ca72031dd638e281a';

  test("Google sign-in posts the ID token with this phone's public key and starts the session", () async {
    final sessions = MemorySessionStore();
    final requests = <http.Request>[];
    final api = ApiClient(
      http: MockClient((request) async {
        requests.add(request);
        return http.Response(
          jsonEncode({
            'access_token': 'a1',
            'refresh_token': 'r1',
            'expires_in': 3600,
            'user': {'user_id': 'usr_1', 'near_account': 'ada.fliq.near'},
          }),
          200,
        );
      }),
      sessions: sessions,
      baseUrl: 'https://api.test',
    );
    final auth = AuthRepositoryImpl(AuthRemoteDataSource(api));

    final result = await auth.signInWithGoogle('id.token', publicKey: publicKey);

    expect(result, isA<Ok<User>>());
    expect(requests.single.url.path, '/auth/google');
    expect(requests.single.headers.containsKey('Authorization'), isFalse);
    expect(jsonDecode(requests.single.body), {'id_token': 'id.token', 'public_key': publicKey});
    expect((await sessions.read())?.accessToken, 'a1');
  });
}
