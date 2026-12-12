import '../../../../core/format/money.dart';
import 'activity_item.dart';

abstract final class ActivityWords {
  static final _crypto = RegExp(
    r'\b(near|usdc|usdt|vault|chain|network|address|gas|token|solana|base|wallet|crypto|intents)\b',
    caseSensitive: false,
  );

  static bool showsCrypto(String text) => _crypto.hasMatch(text);

  static String title(ActivityItem item) {
    if (item.kind == ActivityKind.deposit) return 'Added money';
    final who = showsCrypto(item.partyName) ? (item.isIncoming ? 'someone' : 'an account') : item.partyName;
    return item.isIncoming ? 'From $who' : 'To $who';
  }

  static String amount(ActivityItem item) {
    final usd = item.usd;
    if (usd == null) return '';
    final sign = item.isStopped ? '' : (item.isIncoming ? '+' : '−');
    return '$sign${Money.dollars(usd.replaceFirst('-', ''))}';
  }

  static String status(String status) => switch (status) {
    'paid' || 'received' || 'sent' => 'Done',
    'refunded' => 'Returned to you',
    'refused' => 'Stopped',
    'failed' || 'expired' => "Didn't go through",
    _ => 'On its way',
  };
}
