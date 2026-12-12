import '../../../../core/error/guard.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/dollar_balance.dart';
import '../../domain/repositories/balance_repository.dart';
import '../datasources/balance_remote_data_source.dart';

final class BalanceRepositoryImpl implements BalanceRepository {
  const BalanceRepositoryImpl(this._remote);

  final BalanceRemoteDataSource _remote;

  @override
  Future<Result<DollarBalance>> balance() => guard(_remote.balance);
}
