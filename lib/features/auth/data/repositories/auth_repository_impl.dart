import '../../../../core/error/api_exception.dart';
import '../../../../core/error/guard.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/passkey_challenge.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_data_source.dart';

final class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl(this._remote);

  final AuthRemoteDataSource _remote;

  @override
  Stream<void> get signedOut => _remote.signedOut;

  @override
  Future<bool> hasSession() => _remote.hasSession();

  @override
  Future<Result<void>> sendLink(String email) => guard(() => _remote.sendLink(email));

  @override
  Future<Result<User>> verifyLink(String token) => guard(() => _remote.verifyLink(token));

  @override
  Future<Result<User>> signInWithGoogle(String idToken, {required String publicKey}) =>
      guard(() => _remote.signInWithGoogle(idToken, publicKey: publicKey));

  @override
  Future<Result<PasskeyChallenge>> passkeyChallenge(PasskeyPurpose purpose) =>
      guard(() => _remote.passkeyChallenge(purpose));

  @override
  Future<Result<User>> finishPasskey(PasskeyPurpose purpose, String challengeId, Map<String, dynamic> credential) =>
      guard(() => _remote.finishPasskey(purpose, challengeId, credential));

  @override
  Future<Result<User>> currentUser() => guard(_remote.me);

  @override
  Future<void> signOut() async {
    try {
      await _remote.signOut();
    } on ApiException {
      return;
    }
  }
}
