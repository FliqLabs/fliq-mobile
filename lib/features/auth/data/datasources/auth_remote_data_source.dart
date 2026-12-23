import '../../../../core/network/api_client.dart';
import '../../domain/entities/passkey_challenge.dart';
import '../../domain/entities/user.dart';
import '../models/user_model.dart';

final class AuthRemoteDataSource {
  const AuthRemoteDataSource(this._api);

  final ApiClient _api;

  Stream<void> get signedOut => _api.signedOut;

  Future<bool> hasSession() => _api.hasSession;

  Future<void> sendLink(String email) => _api.post('/auth/email-links', body: {'email': email}, auth: false);

  Future<User> verifyLink(String token) async {
    final session = await _api.post('/auth/email-links/verify', body: {'token': token}, auth: false);
    await _api.startSession(session);
    return UserModel.fromJson(session['user'] as Json);
  }

  /// [publicKey] is this phone's key, which the ID token's nonce names; the API makes the dollar account guarded by it.
  Future<User> signInWithGoogle(String idToken, {required String publicKey}) async {
    final session = await _api.post(
      '/auth/google',
      body: {'id_token': idToken, 'public_key': publicKey},
      auth: false,
    );
    await _api.startSession(session);
    return UserModel.fromJson(session['user'] as Json);
  }

  Future<PasskeyChallenge> passkeyChallenge(PasskeyPurpose purpose) async {
    final json = await _api.post('/auth/passkeys/${purpose.name}/options', auth: false);
    return PasskeyChallenge(challengeId: json['challenge_id'] as String, options: json['options'] as Json);
  }

  Future<User> finishPasskey(PasskeyPurpose purpose, String challengeId, Json credential) async {
    final session = await _api.post(
      '/auth/passkeys/${purpose.name}/verify',
      body: {'challenge_id': challengeId, 'credential': credential},
      auth: false,
    );
    await _api.startSession(session);
    return UserModel.fromJson(session['user'] as Json);
  }

  Future<User> me() async => UserModel.fromJson(await _api.get('/me'));

  Future<void> signOut() async {
    try {
      await _api.post('/auth/logout');
    } finally {
      await _api.endSession();
    }
  }
}
