import '../../../../core/network/api_client.dart';
import '../../../cash_out/domain/entities/local_money.dart';
import '../../domain/entities/activity_item.dart';

/// Reads `GET /activity` and writes a row back in the same shape, so the last history kept on the phone reads the
/// same way as a fresh one.
abstract final class ActivityModel {
  static ActivityPage page(Json json) => ActivityPage(
    items: (json['items'] as List<dynamic>).cast<Json>().map(item).toList(),
    nextCursor: json['next_cursor'] as String?,
  );

  static ActivityItem item(Json json) {
    final party = json['party'] as Json;
    final local = json['local'] as Json?;
    final agent = json['agent'] as Json?;
    final localAmount = local?['amount'] as String?;
    final currency = local?['currency'] as String?;
    return ActivityItem(
      id: json['activity_id'] as String,
      kind: ActivityKind.read(json['kind'] as String),
      status: json['status'] as String,
      at: DateTime.parse(json['at'] as String),
      partyName: party['name'] as String,
      nearAccount: party['near_account'] as String?,
      institution: party['institution'] as String?,
      last4: party['account_last4'] as String?,
      photoUrl: party['photo_url'] as String?,
      usd: json['usd'] as String?,
      nairaAmount: currency == 'NGN' && localAmount != null ? LocalMoney.hundredths(localAmount) ~/ 100 : null,
      provider: json['provider'] as String?,
      agentName: agent?['name'] as String?,
      localAmount: localAmount,
      localCurrency: currency,
      token: json['token'] as String?,
      seconds: json['seconds'] as int?,
      reason: json['reason'] as String?,
      refId: json['ref_id'] as String?,
      txHash: json['tx_hash'] as String?,
    );
  }

  static Json toJson(ActivityItem item) => {
    'activity_id': item.id,
    'kind': item.kind.wire,
    'status': item.status,
    'at': item.at.toUtc().toIso8601String(),
    'party': {
      'name': item.partyName,
      'near_account': item.nearAccount,
      'institution': item.institution,
      'account_last4': item.last4,
      'photo_url': item.photoUrl,
    },
    'provider': item.provider,
    'agent': item.agentName == null ? null : {'name': item.agentName},
    'local': item.localAmount == null ? null : {'amount': item.localAmount, 'currency': item.localCurrency},
    'usd': item.usd,
    'token': item.token,
    'seconds': item.seconds,
    'reason': item.reason,
    'ref_id': item.refId,
    'tx_hash': item.txHash,
  };
}
