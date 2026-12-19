import '../../../../core/error/result.dart';
import '../../../../core/passkey/send_proof.dart';
import '../entities/dollar_send.dart';
import '../entities/payee.dart';

abstract interface class DollarSendRepository {
  Future<Result<DollarSendDraft>> draft(Payee payee, String usd);
  Future<Result<DollarSendState>> approve(String sendId, SendProof proof);
}
