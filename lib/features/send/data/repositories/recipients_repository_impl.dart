import '../../../../core/error/guard.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/institution.dart';
import '../../domain/entities/saved_bank.dart';
import '../../domain/entities/verified_account.dart';
import '../../domain/repositories/recipients_repository.dart';
import '../datasources/send_remote_data_source.dart';

final class RecipientsRepositoryImpl implements RecipientsRepository {
  RecipientsRepositoryImpl(this._remote);

  final SendRemoteDataSource _remote;
  List<Institution>? _institutions;

  @override
  Future<Result<List<SavedBank>>> savedBanks() => guard(_remote.savedBanks);

  @override
  Future<Result<List<Institution>>> institutions() async {
    final cached = _institutions;
    if (cached != null) return Ok(cached);
    final fetched = await guard(_remote.institutions);
    if (fetched case Ok(:final value)) _institutions = value;
    return fetched;
  }

  @override
  Future<Result<VerifiedAccount>> verify({required String bankCode, required String number}) =>
      guard(() => _remote.verify(bankCode, number));

  @override
  Future<Result<SavedBank>> save(VerifiedAccount account) => guard(() => _remote.save(account));

  @override
  Future<Result<void>> markOwn(String recipientId, {required bool own}) =>
      guard(() => _remote.markOwn(recipientId, own: own));

  @override
  Future<Result<void>> remove(String recipientId) => guard(() => _remote.remove(recipientId));
}
