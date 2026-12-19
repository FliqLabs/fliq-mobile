import '../../../../core/network/api_client.dart';
import '../../../../core/passkey/approval.dart';
import '../../../../core/passkey/send_proof.dart';
import '../../../cash_out/data/datasources/cash_out_remote_data_source.dart';
import '../../../pay/domain/entities/dollar_amount.dart';
import '../../../pay/domain/entities/dollar_send.dart';
import '../../domain/entities/earn_overview.dart';

/// `GET /earn`, `POST /earn/moves`, and the send endpoints a move is approved and followed through.
final class EarnRemoteDataSource {
  const EarnRemoteDataSource(this._api);

  final ApiClient _api;

  Future<EarnOverview> overview() async => overviewFrom(await _api.get('/earn'));

  Future<DollarSendDraft> draftMove({
    required String product,
    required EarnDirection direction,
    required int cents,
    required bool all,
    required String key,
  }) async {
    final json = await _api.post(
      '/earn/moves',
      body: {
        'product': product,
        'direction': direction.wire,
        if (all) 'all': true else 'usd': DollarAmount.decimal(cents),
      },
      headers: {'Idempotency-Key': key},
    );
    final receive = json['receive'] as Json;
    return DollarSendDraft(
      sendId: json['send_id'] as String,
      toName: json['to_name'] as String,
      usd: json['usd'] as String,
      feeUsd: json['fee_usd'] as String,
      receiveAmount: receive['amount'] as String,
      receiveCurrency: receive['currency'] as String,
      approval: CashOutRemoteDataSource.approval(json['approval'] as Json),
    );
  }

  Future<Approval> renew(String sendId) async =>
      CashOutRemoteDataSource.approval((await _api.post('/sends/$sendId/renew'))['approval'] as Json);

  Future<DollarSendState> approve(String sendId, SendProof proof, {required String key}) async {
    final json = await _api.post('/sends/$sendId/approve', body: proof.body, headers: {'Idempotency-Key': key});
    return DollarSendState.values.byName(json['state'] as String);
  }

  Future<SendProgress> progress(String sendId) async =>
      SendProgress.read((await _api.get('/money/sends/$sendId'))['state'] as String);

  static EarnOverview overviewFrom(Json json) => EarnOverview(
    enabled: json['enabled'] as bool? ?? false,
    balanceUsd: json['balance_usd'] as String? ?? '0',
    earnedUsd: json['earned_usd'] as String? ?? '0',
    apy: json['apy'] as String? ?? '0',
    perDayUsd: json['per_day_usd'] as String? ?? '0',
    products: [
      for (final item in (json['products'] as List<dynamic>? ?? const []).cast<Json>())
        EarnProduct(
          id: item['id'] as String,
          name: item['name'] as String,
          description: item['description'] as String? ?? '',
          apy: item['apy'] as String? ?? '0',
          supplyApy: item['supply_apy'] as String? ?? '0',
          rewardsApy: item['rewards_apy'] as String? ?? '0',
          balanceUsd: item['balance_usd'] as String? ?? '0',
          balanceKnown: item['balance_known'] as bool? ?? true,
        ),
    ],
  );
}
