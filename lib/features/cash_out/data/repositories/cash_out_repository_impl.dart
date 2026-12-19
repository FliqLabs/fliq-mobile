import '../../../../core/error/guard.dart';
import '../../../../core/error/result.dart';
import '../../../../core/passkey/approval.dart';
import '../../../../core/passkey/send_proof.dart';
import '../../../pay/domain/entities/dollar_send.dart';
import '../../../send/domain/entities/institution.dart';
import '../../../send/domain/entities/saved_bank.dart';
import '../../../send/domain/entities/verified_account.dart';
import '../../domain/entities/cash_out.dart';
import '../../domain/entities/cash_out_quote.dart';
import '../../domain/entities/cash_out_rate.dart';
import '../../domain/entities/payout_country.dart';
import '../../domain/repositories/cash_out_repository.dart';
import '../../domain/repositories/payout_accounts_repository.dart';
import '../datasources/cash_out_remote_data_source.dart';

final class CashOutRepositoryImpl implements CashOutRepository, PayoutAccountsRepository {
  const CashOutRepositoryImpl(this._remote);

  final CashOutRemoteDataSource _remote;

  @override
  Future<Result<CashOutRate>> rate(PayoutCountry country) => guard(() => _remote.rate(country));

  @override
  Future<Result<CashOutQuote>> draft({
    required String recipientId,
    required String usd,
    required String idempotencyKey,
  }) => guard(() => _remote.draft(recipientId: recipientId, usd: usd, key: idempotencyKey));

  @override
  Future<Result<Approval>> renew(String sendId) => guard(() => _remote.renew(sendId));

  @override
  Future<Result<DollarSendState>> approve(String sendId, SendProof proof, {required String idempotencyKey}) =>
      guard(() => _remote.approve(sendId, proof, key: idempotencyKey));

  @override
  Future<Result<CashOut>> cashOut(String cashOutId) => guard(() => _remote.cashOut(cashOutId));

  @override
  Future<Result<List<Institution>>> institutions(PayoutCountry country) => guard(() => _remote.institutions(country));

  @override
  Future<Result<VerifiedAccount>> verify(PayoutCountry country, {required String bankCode, required String number}) =>
      guard(() => _remote.verify(country, bankCode, number));

  @override
  Future<Result<SavedBank>> save(PayoutCountry country, VerifiedAccount account) =>
      guard(() => _remote.save(country, account));
}
