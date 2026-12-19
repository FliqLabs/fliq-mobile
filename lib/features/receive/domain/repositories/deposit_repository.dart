import '../../../../core/error/result.dart';
import '../entities/deposit_address.dart';
import '../entities/deposit_source.dart';
import '../entities/deposit_status.dart';

abstract interface class DepositRepository {
  Future<Result<List<DepositSource>>> sources();

  /// Reserves an address that lands what it receives in the dollar balance.
  Future<Result<DepositAddress>> reserve(DepositSource source);

  Future<Result<DepositStatus>> status(DepositAddress deposit);
}
