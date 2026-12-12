import '../../../../core/error/result.dart';
import '../entities/user.dart';

abstract interface class AuthRepository {
  Stream<void> get signedOut;
  Future<bool> hasSession();
  Future<Result<void>> sendLink(String email);
  Future<Result<User>> verifyLink(String token);
  Future<Result<User>> currentUser();
  Future<void> signOut();
}
