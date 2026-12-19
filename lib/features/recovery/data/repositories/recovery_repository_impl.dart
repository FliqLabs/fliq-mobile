import '../../../../core/error/guard.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/passkey.dart';
import '../../domain/repositories/recovery_repository.dart';
import '../datasources/recovery_remote_data_source.dart';

final class RecoveryRepositoryImpl implements RecoveryRepository {
  const RecoveryRepositoryImpl(this._remote);

  final RecoveryRemoteDataSource _remote;

  @override
  Future<Result<List<Passkey>>> passkeys() => guard(_remote.passkeys);
}
