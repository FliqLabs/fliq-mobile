import '../../../../core/error/api_exception.dart';
import '../../../../core/error/result.dart';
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
  Future<Result<void>> sendLink(String email) => _guard(() => _remote.sendLink(email));

  @override
  Future<Result<User>> verifyLink(String token) => _guard(() => _remote.verifyLink(token));

  @override
  Future<Result<User>> currentUser() => _guard(_remote.me);

  @override
  Future<void> signOut() async {
    try {
      await _remote.signOut();
    } on ApiException {
      return;
    }
  }

  Future<Result<T>> _guard<T>(Future<T> Function() call) async {
    try {
      return Ok(await call());
    } on ApiException catch (error) {
      return Err(error.failure);
    }
  }
}
