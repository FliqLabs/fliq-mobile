import '../../../../core/error/guard.dart';
import '../../../../core/error/result.dart';
import '../../../../core/passkey/send_proof.dart';
import '../../domain/entities/dollar_send.dart';
import '../../domain/entities/payee.dart';
import '../../domain/repositories/dollar_send_repository.dart';
import '../datasources/dollar_send_remote_data_source.dart';

final class DollarSendRepositoryImpl implements DollarSendRepository {
  const DollarSendRepositoryImpl(this._remote);

  final DollarSendRemoteDataSource _remote;

  @override
  Future<Result<DollarSendDraft>> draft(Payee payee, String usd) => guard(() => _remote.draft(payee, usd));

  @override
  Future<Result<DollarSendState>> approve(String sendId, SendProof proof) =>
      guard(() => _remote.approve(sendId, proof));
}
