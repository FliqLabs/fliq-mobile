import '../../../../core/error/result.dart';
import '../../../../core/passkey/approval.dart';
import '../../../../core/passkey/send_proof.dart';
import '../../../pay/domain/entities/dollar_send.dart';
import '../entities/cash_out.dart';
import '../entities/cash_out_quote.dart';
import '../entities/cash_out_rate.dart';
import '../entities/payout_country.dart';

abstract interface class CashOutRepository {
  Future<Result<CashOutRate>> rate(PayoutCountry country);

  /// Opens the payout and drafts the send that funds it. Nothing moves until it is approved.
  Future<Result<CashOutQuote>> draft({
    required String recipientId,
    required String usd,
    required String idempotencyKey,
  });

  /// A fresh request to approve for the same draft: Solana forgets a prepared send after about 30 seconds.
  Future<Result<Approval>> renew(String sendId);

  Future<Result<DollarSendState>> approve(String sendId, SendProof proof, {required String idempotencyKey});

  Future<Result<CashOut>> cashOut(String cashOutId);
}
