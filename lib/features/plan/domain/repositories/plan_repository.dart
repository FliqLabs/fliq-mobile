import '../../../../core/error/result.dart';
import '../../../../core/passkey/send_proof.dart';
import '../../../pay/domain/entities/dollar_send.dart';
import '../entities/plan.dart';

/// Buying Plus drafts a dollar send to fliq, approved with `POST /sends/{id}/approve` like any send.
abstract interface class PlanRepository {
  Future<Result<PlanOverview>> plan();

  Future<Result<PlusPurchase>> buyPlus();

  Future<Result<DollarSendState>> approve(String sendId, SendProof proof);
}
