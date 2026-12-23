import '../../../../core/error/result.dart';
import '../entities/passkey_challenge.dart';
import '../entities/user.dart';

abstract interface class AuthRepository {
  Stream<void> get signedOut;
  Future<bool> hasSession();
  Future<Result<void>> sendLink(String email);
  Future<Result<User>> verifyLink(String token);
  /// [publicKey] is this phone's P-256 key in compressed hex; the account's dollar account is guarded by it.
  Future<Result<User>> signInWithGoogle(String idToken, {required String publicKey});
  Future<Result<PasskeyChallenge>> passkeyChallenge(PasskeyPurpose purpose);
  Future<Result<User>> finishPasskey(PasskeyPurpose purpose, String challengeId, Map<String, dynamic> credential);
  Future<Result<User>> currentUser();
  Future<void> signOut();
}
