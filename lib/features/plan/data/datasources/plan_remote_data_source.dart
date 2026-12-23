import '../../../../core/network/api_client.dart';
import '../../../../core/passkey/send_proof.dart';
import '../../../cash_out/data/datasources/cash_out_remote_data_source.dart';
import '../../../pay/domain/entities/dollar_send.dart';
import '../../domain/entities/plan.dart';

/// `GET /plan`, `POST /plan/plus`, and the approve call the payment goes through.
final class PlanRemoteDataSource {
  const PlanRemoteDataSource(this._api);

  final ApiClient _api;

  Future<PlanOverview> plan() async => planFrom(await _api.get('/plan'));

  Future<PlusPurchase> buyPlus() async => purchaseFrom(await _api.post('/plan/plus'));

  Future<DollarSendState> approve(String sendId, SendProof proof) async {
    final json = await _api.post('/sends/$sendId/approve', body: proof.body);
    return DollarSendState.values.byName(json['state'] as String);
  }

  static PlanOverview planFrom(Json json) {
    final points = json['points'] as Json;
    final plus = json['plus'] as Json;
    final free = json['free'] as Json;
    return PlanOverview(
      enabled: json['enabled'] as bool? ?? false,
      kind: json['plan'] == 'plus' ? PlanKind.plus : PlanKind.free,
      coveredSends: json['covered_sends'] as int,
      coveredSendsLeft: json['covered_sends_left'] as int,
      resetsAt: _date(json['resets_at']),
      endsAt: _date(json['ends_at']),
      pending: json['pending'] as bool? ?? false,
      feeUsd: json['fee_usd'] as String,
      points: PlanPoints(
        balance: points['balance'] as int,
        thisMonth: points['this_month'] as int,
        multiplier: points['multiplier'] as int,
      ),
      plus: PlusOffer(
        priceUsd: plus['price_usd'] as String,
        coveredSends: plus['covered_sends'] as int,
        days: plus['days'] as int,
        pointsMultiplier: plus['points_multiplier'] as int,
      ),
      free: FreeAllowance(coveredSends: free['covered_sends'] as int, days: free['days'] as int),
      history: [
        for (final item in (json['history'] as List<dynamic>? ?? const []).cast<Json>())
          PointsAward(
            points: item['points'] as int,
            kind: item['kind'] as String,
            note: item['note'] as String?,
            at: DateTime.parse(item['at'] as String),
          ),
      ],
    );
  }

  static PlusPurchase purchaseFrom(Json json) {
    final receive = json['receive'] as Json;
    return PlusPurchase(
      draft: DollarSendDraft(
        sendId: json['send_id'] as String,
        toName: json['to_name'] as String,
        usd: json['usd'] as String,
        feeUsd: json['fee_usd'] as String,
        receiveAmount: receive['amount'] as String,
        receiveCurrency: receive['currency'] as String,
        approval: CashOutRemoteDataSource.approval(json['approval'] as Json),
      ),
      planId: json['plan_id'] as String,
    );
  }

  static DateTime? _date(Object? value) => value is String ? DateTime.parse(value) : null;
}
