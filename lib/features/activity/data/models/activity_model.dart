import '../../../../core/network/api_client.dart';
import '../../domain/entities/activity_item.dart';

abstract final class ActivityModel {
  static ActivityPage page(Json json) => ActivityPage(
    items: (json['items'] as List<dynamic>).cast<Json>().map(item).toList(),
    nextCursor: json['next_cursor'] as String?,
  );

  static ActivityItem item(Json json) {
    final party = json['party'] as Json;
    final local = json['local'] as Json?;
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
      nairaAmount: local?['currency'] == 'NGN' ? int.tryParse(local!['amount'] as String) : null,
    );
  }
}
