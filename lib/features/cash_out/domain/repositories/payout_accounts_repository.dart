import '../../../../core/error/result.dart';
import '../../../send/domain/entities/institution.dart';
import '../../../send/domain/entities/saved_bank.dart';
import '../../../send/domain/entities/verified_account.dart';
import '../entities/payout_country.dart';

/// Banks and mobile money in every country fliq cashes out to.
abstract interface class PayoutAccountsRepository {
  Future<Result<List<Institution>>> institutions(PayoutCountry country);
  Future<Result<VerifiedAccount>> verify(PayoutCountry country, {required String bankCode, required String number});
  Future<Result<SavedBank>> save(PayoutCountry country, VerifiedAccount account);
}
