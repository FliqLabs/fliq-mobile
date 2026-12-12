import '../../../activity/domain/entities/activity_item.dart';

abstract final class Conversation {
  static const quickDollars = [5, 10, 20];

  static String? lastSentUsd(List<ActivityItem> messages) {
    for (final item in messages.reversed) {
      if (!item.isIncoming && !item.isStopped && item.usd != null) return item.usd;
    }
    return null;
  }

  static String status(ActivityItem item) {
    if (item.isStopped) return "Didn't go through";
    if (item.isIncoming) return 'Received';
    return item.status == 'pending' ? 'On its way' : 'Delivered';
  }
}
