import '../../../../core/error/result.dart';
import '../../../identity/domain/entities/kyc.dart';
import '../entities/bank_top_up.dart';

abstract interface class TopUpRepository {
  Future<Result<BankTopUp>> create(int naira, {Kyc? kyc});
  Future<Result<BankTopUp>> status(String id);

  /// Whether the identity details the naira partner needs are saved.
  Future<Result<KycStatus>> kycStatus();

  /// Saves them once, before the first top-up. Saving again replaces them.
  Future<Result<void>> saveKyc(Kyc kyc);
}
