import '../../../../core/error/result.dart';
import '../../../../core/passkey/approval.dart';
import '../../../../core/passkey/send_proof.dart';
import '../../../pay/domain/entities/dollar_send.dart';
import '../entities/earn_overview.dart';

/// Earn moves are drafted like a dollar send: approved with `POST /sends/{id}/approve`, then followed with
/// `GET /money/sends/{id}` until they land.
abstract interface class EarnRepository {
  Future<Result<EarnOverview>> overview();

  /// [cents] is ignored when [all] takes everything out.
  Future<Result<DollarSendDraft>> draftMove({
    required String product,
    required EarnDirection direction,
    required int cents,
    required bool all,
    required String idempotencyKey,
  });

  Future<Result<Approval>> renew(String sendId);

  Future<Result<DollarSendState>> approve(String sendId, SendProof proof, {required String idempotencyKey});

  Future<Result<SendProgress>> progress(String sendId);
}
