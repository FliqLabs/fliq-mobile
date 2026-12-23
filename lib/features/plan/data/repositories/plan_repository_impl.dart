import '../../../../core/error/guard.dart';
import '../../../../core/error/result.dart';
import '../../../../core/passkey/send_proof.dart';
import '../../../pay/domain/entities/dollar_send.dart';
import '../../domain/entities/plan.dart';
import '../../domain/repositories/plan_repository.dart';
import '../datasources/plan_remote_data_source.dart';

final class PlanRepositoryImpl implements PlanRepository {
  const PlanRepositoryImpl(this._remote);

  final PlanRemoteDataSource _remote;

  @override
  Future<Result<PlanOverview>> plan() => guard(_remote.plan);

  @override
  Future<Result<PlusPurchase>> buyPlus() => guard(_remote.buyPlus);

  @override
  Future<Result<DollarSendState>> approve(String sendId, SendProof proof) =>
      guard(() => _remote.approve(sendId, proof));
}
