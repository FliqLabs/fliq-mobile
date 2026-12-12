import '../../../../core/error/result.dart';
import '../entities/bank_top_up.dart';
import '../entities/kyc.dart';

abstract interface class TopUpRepository {
  Future<Result<BankTopUp>> create(int naira, {Kyc? kyc});
  Future<Result<BankTopUp>> status(String id);
}
