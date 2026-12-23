import 'package:equatable/equatable.dart';

/// One notification the owner can turn on or off, in the order Settings > Notifications lists them.
enum Notice {
  received('Received in your balance'),
  payoutPaid('Payout paid'),
  payoutRefunded('Payout refunded'),
  agentPaid('An agent paid'),
  agentRefused('An agent was refused'),
  capAlmostReached('Daily cap almost reached', detail: 'At 80%'),
  rateAlert('Rate alert'),
  weeklySummary('Weekly summary');

  const Notice(this.title, {this.detail});

  final String title;
  final String? detail;
}

/// `GET /me/notification-settings`: which notifications the user wants. The server sends them, so it keeps the
/// choices, and they follow the person to a new phone.
final class NotificationSettings extends Equatable {
  const NotificationSettings({required this.on, this.rateCurrency = 'NGN', this.rateAbove});

  factory NotificationSettings.fromJson(Map<String, dynamic> json) {
    final rate = json['rate_alert'] as Map<String, dynamic>? ?? const {};
    bool flag(String key) => json[key] as bool? ?? false;
    return NotificationSettings(
      on: {
        if (flag('received')) Notice.received,
        if (flag('payout_paid')) Notice.payoutPaid,
        if (flag('payout_refunded')) Notice.payoutRefunded,
        if (flag('agent_paid')) Notice.agentPaid,
        if (flag('agent_refused')) Notice.agentRefused,
        if (flag('cap_almost_reached')) Notice.capAlmostReached,
        if (rate['enabled'] as bool? ?? false) Notice.rateAlert,
        if (flag('weekly_summary')) Notice.weeklySummary,
      },
      rateCurrency: (rate['currency'] as String?)?.toUpperCase() ?? 'NGN',
      rateAbove: (rate['above'] as num?)?.toDouble(),
    );
  }

  /// What the server holds for someone who never chose: money and agent notices on, rates off.
  static const newUser = NotificationSettings(
    on: {
      Notice.received,
      Notice.payoutPaid,
      Notice.payoutRefunded,
      Notice.agentPaid,
      Notice.agentRefused,
      Notice.capAlmostReached,
    },
  );

  /// The currencies a rate alert can watch, as the server allows.
  static const alertable = ['NGN', 'KES'];

  final Set<Notice> on;
  final String rateCurrency;

  /// The rate alert fires when $1 pays more than this, in [rateCurrency]. Null until the owner picks one.
  final double? rateAbove;

  bool isOn(Notice notice) => on.contains(notice);

  NotificationSettings turned(Notice notice, bool value) => NotificationSettings(
    on: value ? {...on, notice} : ({...on}..remove(notice)),
    rateCurrency: rateCurrency,
    rateAbove: rateAbove,
  );

  NotificationSettings withRate(double above, String currency) =>
      NotificationSettings(on: on, rateCurrency: currency, rateAbove: above);

  /// "When $1 beats ₦1,450", or null before a rate is picked.
  String? get rateDetail => rateAbove == null ? null : 'When \$1 beats ${symbol(rateCurrency)}${whole(rateAbove!)}';

  static String symbol(String currency) => currency == 'KES' ? 'KSh' : '₦';

  static String whole(double value) {
    final digits = value.round().toString();
    return digits.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  }

  /// The next round ten above today's rate: ₦1,452.30 suggests ₦1,460.
  static double suggestAbove(double rate) => (rate / 10).floorToDouble() * 10 + 10;

  static double fallback(String currency) => currency == 'KES' ? 135 : 1500;

  /// The alert only counts as on once it has a rate, because the server refuses one without.
  Map<String, dynamic> toJson() => {
    'received': isOn(Notice.received),
    'payout_paid': isOn(Notice.payoutPaid),
    'payout_refunded': isOn(Notice.payoutRefunded),
    'agent_paid': isOn(Notice.agentPaid),
    'agent_refused': isOn(Notice.agentRefused),
    'cap_almost_reached': isOn(Notice.capAlmostReached),
    'rate_alert': {
      'enabled': isOn(Notice.rateAlert) && rateAbove != null,
      'currency': rateCurrency,
      'above': rateAbove,
    },
    'weekly_summary': isOn(Notice.weeklySummary),
  };

  @override
  List<Object?> get props => [on, rateCurrency, rateAbove];
}
