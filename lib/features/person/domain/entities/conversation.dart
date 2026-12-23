import '../../../../core/format/money.dart';
import '../../../activity/domain/entities/activity_item.dart';

abstract final class Conversation {
  /// Shown when you have not paid this person yet, as the iPhone's chat.
  static const quickDollars = ['5', '10', '20'];

  /// The last three different amounts you sent them, newest first, as the iPhone's PaymentThread.usualAmounts.
  static List<String> usualAmounts(List<ActivityItem> messages) {
    final seen = <int>[];
    final amounts = <String>[];
    for (final item in messages.reversed) {
      if (item.isIncoming || item.usd == null) continue;
      final cents = Money.cents(item.usd!).abs();
      if (cents == 0 || seen.contains(cents)) continue;
      seen.add(cents);
      amounts.add('${cents ~/ 100}.${(cents % 100).toString().padLeft(2, '0')}');
      if (seen.length == 3) break;
    }
    return amounts;
  }

  /// The chips above the composer: your usual amounts, or $5, $10 and $20.
  static List<String> suggestions(List<ActivityItem> messages) {
    final usual = usualAmounts(messages);
    return usual.isEmpty ? quickDollars : usual;
  }

  /// "$5" or "$7.50": whole dollars drop the cents, as the iPhone's Money.dollars.
  static String dollars(String decimal) {
    final cents = Money.cents(decimal).abs();
    final whole = Money.amount('${cents ~/ 100}').split('.').first;
    return cents % 100 == 0 ? '\$$whole' : '\$$whole.${(cents % 100).toString().padLeft(2, '0')}';
  }

  static String status(ActivityItem item) {
    if (item.isStopped) return "Didn't go through";
    return item.isIncoming ? 'Received' : 'Sent';
  }
}
