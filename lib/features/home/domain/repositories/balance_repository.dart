import '../../../../core/error/result.dart';
import '../entities/dollar_balance.dart';

abstract interface class BalanceRepository {
  Future<Result<DollarBalance>> balance();
}
