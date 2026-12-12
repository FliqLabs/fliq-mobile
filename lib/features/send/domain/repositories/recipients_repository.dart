import '../../../../core/error/result.dart';
import '../entities/institution.dart';
import '../entities/saved_bank.dart';
import '../entities/verified_account.dart';

abstract interface class RecipientsRepository {
  Future<Result<List<SavedBank>>> savedBanks();
  Future<Result<List<Institution>>> institutions();
  Future<Result<VerifiedAccount>> verify({required String bankCode, required String number});
  Future<Result<SavedBank>> save(VerifiedAccount account);
  Future<Result<void>> markOwn(String recipientId, {required bool own});
  Future<Result<void>> remove(String recipientId);
}
