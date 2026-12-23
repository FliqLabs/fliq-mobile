import '../../../../core/network/api_client.dart';
import '../../../../core/passkey/approval.dart';
import '../../../../core/passkey/send_proof.dart';
import '../../domain/entities/dollar_send.dart';
import '../../domain/entities/payee.dart';

final class DollarSendRemoteDataSource {
  const DollarSendRemoteDataSource(this._api);

  final ApiClient _api;

  Future<DollarSendDraft> draft(Payee payee, String usd) async {
    final to = switch (payee) {
      PersonPayee(:final handle) => {'person': handle},
      BankPayee(:final recipientId) => {'recipient_id': recipientId},
      WalletPayee(:final address, :final chain) => {'address': address, 'chain': chain},
    };
    final json = await _api.post('/sends/dollars', body: {'to': to, 'usd': usd});
    final receive = json['receive'] as Json;
    final approval = json['approval'] as Json;
    return DollarSendDraft(
      sendId: json['send_id'] as String,
      toName: json['to_name'] as String,
      usd: json['usd'] as String,
      feeUsd: json['fee_usd'] as String,
      receiveAmount: receive['amount'] as String,
      receiveCurrency: receive['currency'] as String,
      crossingId: json['crossing_id'] as String?,
      approval: Approval(
        body: approval['body'] as String,
        rpId: approval['rp_id'] as String,
        credentialIds: (approval['credential_ids'] as List<dynamic>).cast<String>(),
      ),
    );
  }

  Future<DollarSendState> approve(String sendId, SendProof proof) async {
    final json = await _api.post('/sends/$sendId/approve', body: proof.body);
    return DollarSendState.values.byName(json['state'] as String);
  }
}
