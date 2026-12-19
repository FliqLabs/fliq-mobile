import '../../../../core/network/api_client.dart';
import '../../../../core/passkey/approval.dart';
import '../../../../core/passkey/send_proof.dart';
import '../../../pay/domain/entities/dollar_send.dart';
import '../../../send/data/models/send_models.dart';
import '../../../send/domain/entities/institution.dart';
import '../../../send/domain/entities/saved_bank.dart';
import '../../../send/domain/entities/verified_account.dart';
import '../../domain/entities/cash_out.dart';
import '../../domain/entities/cash_out_quote.dart';
import '../../domain/entities/cash_out_rate.dart';
import '../../domain/entities/local_money.dart';
import '../../domain/entities/payout_country.dart';

/// `GET /rates`, `POST /sends/dollars` to a saved account, `/sends/{id}/renew`, `/sends/{id}/approve`,
/// `GET /money/cash-outs/{id}`, and the institutions and accounts of every payout country.
final class CashOutRemoteDataSource {
  const CashOutRemoteDataSource(this._api);

  final ApiClient _api;

  Future<CashOutRate> rate(PayoutCountry country) async {
    final json = await _api.get('/rates/usdc/${country.currency.toLowerCase()}', auth: false);
    return CashOutRate(currency: country.currency, perDollarE4: LocalMoney.rateE4(json['rate']));
  }

  Future<CashOutQuote> draft({required String recipientId, required String usd, required String key}) async {
    final json = await _api.post(
      '/sends/dollars',
      body: {
        'to': {'recipient_id': recipientId},
        'usd': usd,
      },
      headers: {'Idempotency-Key': key},
    );
    final receive = json['receive'] as Json;
    return CashOutQuote(
      sendId: json['send_id'] as String,
      cashOutId: json['cash_out_id'] as String?,
      toName: json['to_name'] as String,
      usdCents: LocalMoney.hundredths(json['usd'] as String),
      feeCents: LocalMoney.hundredths(json['fee_usd'] as String),
      receiveHundredths: LocalMoney.hundredths(receive['amount'] as String),
      currency: receive['currency'] as String,
      approval: approval(json['approval'] as Json),
    );
  }

  Future<Approval> renew(String sendId) async =>
      approval((await _api.post('/sends/$sendId/renew'))['approval'] as Json);

  Future<DollarSendState> approve(String sendId, SendProof proof, {required String key}) async {
    final json = await _api.post('/sends/$sendId/approve', body: proof.body, headers: {'Idempotency-Key': key});
    return DollarSendState.values.byName(json['state'] as String);
  }

  Future<CashOut> cashOut(String cashOutId) async {
    final json = await _api.get('/money/cash-outs/$cashOutId');
    return CashOut(
      id: json['cash_out_id'] as String,
      stage: CashOutStage.read(json['state'] as String),
      reference: json['fiat_reference'] as String?,
    );
  }

  Future<List<Institution>> institutions(PayoutCountry country) async =>
      SendModels.items(await _api.get('/institutions', query: {'country': country.code}), SendModels.institution);

  Future<VerifiedAccount> verify(PayoutCountry country, String bankCode, String number) async =>
      SendModels.verifiedAccount(
        await _api.post('/accounts/verify', body: {'bank': bankCode, 'number': number, 'country': country.code}),
      );

  Future<SavedBank> save(PayoutCountry country, VerifiedAccount account) async => SendModels.savedBank(
    await _api.post('/recipients', body: {'bank': account.bankCode, 'number': account.number, 'country': country.code}),
  );

  static Approval approval(Json json) => Approval(
    body: json['body'] as String,
    rpId: json['rp_id'] as String,
    credentialIds: (json['credential_ids'] as List<dynamic>).cast<String>(),
  );
}
