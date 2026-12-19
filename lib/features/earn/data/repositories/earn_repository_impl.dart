import '../../../../core/error/guard.dart';
import '../../../../core/error/result.dart';
import '../../../../core/passkey/approval.dart';
import '../../../../core/passkey/send_proof.dart';
import '../../../pay/domain/entities/dollar_send.dart';
import '../../domain/entities/earn_overview.dart';
import '../../domain/repositories/earn_repository.dart';
import '../datasources/earn_remote_data_source.dart';

final class EarnRepositoryImpl implements EarnRepository {
  const EarnRepositoryImpl(this._remote);

  final EarnRemoteDataSource _remote;

  @override
  Future<Result<EarnOverview>> overview() => guard(_remote.overview);

  @override
  Future<Result<DollarSendDraft>> draftMove({
    required String product,
    required EarnDirection direction,
    required int cents,
    required bool all,
    required String idempotencyKey,
  }) => guard(
    () => _remote.draftMove(product: product, direction: direction, cents: cents, all: all, key: idempotencyKey),
  );

  @override
  Future<Result<Approval>> renew(String sendId) => guard(() => _remote.renew(sendId));

  @override
  Future<Result<DollarSendState>> approve(String sendId, SendProof proof, {required String idempotencyKey}) =>
      guard(() => _remote.approve(sendId, proof, key: idempotencyKey));

  @override
  Future<Result<SendProgress>> progress(String sendId) => guard(() => _remote.progress(sendId));
}
