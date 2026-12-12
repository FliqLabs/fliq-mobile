import '../../../../core/network/api_client.dart';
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

  Future<User> me() async => UserModel.fromJson(await _api.get('/me'));

  Future<void> signOut() async {
    try {
      await _api.post('/auth/logout');
    } finally {
      await _api.endSession();
    }
  }
}
