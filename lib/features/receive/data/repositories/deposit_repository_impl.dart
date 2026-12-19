import '../../../../core/error/guard.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/deposit_address.dart';
import '../../domain/entities/deposit_source.dart';
import '../../domain/entities/deposit_status.dart';
import '../../domain/repositories/deposit_repository.dart';
import '../datasources/deposit_remote_data_source.dart';

final class DepositRepositoryImpl implements DepositRepository {
  const DepositRepositoryImpl(this._remote);

  final DepositRemoteDataSource _remote;

  @override
  Future<Result<List<DepositSource>>> sources() => guard(_remote.sources);

  @override
  Future<Result<DepositAddress>> reserve(DepositSource source) => guard(() => _remote.reserve(source));

  @override
  Future<Result<DepositStatus>> status(DepositAddress deposit) => guard(() => _remote.status(deposit.depositId));
}
