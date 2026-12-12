import '../../../../core/error/api_exception.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/dollar_balance.dart';
import '../../domain/repositories/balance_repository.dart';
import '../datasources/balance_remote_data_source.dart';

final class BalanceRepositoryImpl implements BalanceRepository {
  const BalanceRepositoryImpl(this._remote);

  final BalanceRemoteDataSource _remote;

  @override
  Future<Result<DollarBalance>> balance() async {
    try {
      return Ok(await _remote.balance());
    } on ApiException catch (error) {
      return Err(error.failure);
    }
  }
}
