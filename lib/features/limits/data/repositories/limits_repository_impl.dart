import '../../../../core/error/guard.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/limits.dart';
import '../../domain/repositories/limits_repository.dart';
import '../datasources/limits_remote_data_source.dart';

final class LimitsRepositoryImpl implements LimitsRepository {
  const LimitsRepositoryImpl(this._remote);

  final LimitsRemoteDataSource _remote;

  @override
  Future<Result<Limits>> limits() => guard(_remote.limits);

  @override
  Future<Result<Limits>> setDailyLimit(int? cents) => guard(() => _remote.setDailyLimit(cents));

  @override
  Future<Result<Limits>> cancelPending() => guard(_remote.cancelPending);
}
