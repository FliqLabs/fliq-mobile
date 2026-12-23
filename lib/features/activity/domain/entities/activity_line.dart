import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';

import '../../../../core/format/money.dart';
import '../../../cash_out/domain/entities/local_money.dart';
import '../../../cash_out/domain/entities/payout_country.dart';
import '../../../receive/domain/entities/deposit_source.dart';
import '../../../send/domain/entities/institution.dart';
import 'activity_item.dart';

/// The leading mark of a row: the bank's logo, the person's photo, the coin's network, or an arrow.
sealed class ActivityBadge extends Equatable {
  const ActivityBadge();

  @override
  List<Object?> get props => [];
}

final class BankBadge extends ActivityBadge {
  const BankBadge({required this.name, this.logoKey});

  final String name;
  final String? logoKey;

  @override
  List<Object?> get props => [name, logoKey];
}

final class SourceBadge extends ActivityBadge {
  const SourceBadge(this.source);

  final DepositSource source;

  @override
  List<Object?> get props => [source];
}

final class NigerianBankBadge extends ActivityBadge {
  const NigerianBankBadge();
}

final class IncomingBadge extends ActivityBadge {
  const IncomingBadge();
}

final class PersonBadge extends ActivityBadge {
  const PersonBadge({required this.name, this.photoUrl, required this.incoming});

  final String name;
  final String? photoUrl;
  final bool incoming;

  @override
  List<Object?> get props => [name, photoUrl, incoming];
}

enum ActivityOutcome { done, moving, refunded, refused, failed }

/// How the status reads: green when it worked, grey while it moves or came back, amber or red when it did not.
enum StatusTone { good, quiet, warning, danger }

final class ActivityStep extends Equatable {
  const ActivityStep(this.title, this.detail, {required this.done});

  final String title;
  final String detail;
  final bool done;

  @override
  List<Object?> get props => [title, detail, done];
}

/// What one Activity row says, worked out once from a row of `GET /activity`, so the Activity list, Home's Recent
/// card, the detail sheet and the receipt always agree. The words are the iPhone's.
final class ActivityLine extends Equatable {
  const ActivityLine({
    required this.item,
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.statusText,
    required this.tone,
    required this.outcome,
    required this.category,
    required this.facts,
    required this.steps,
    this.dollars,
    this.cashOutId,
    this.bankReference,
  });

  static const notReceived = 'Not received';
  static const contactUs = "Contact us and we'll sort it out.";

  /// Networks a send to an outside wallet can name ("Base wallet 0x12ab...9f3c"), each with its logo.
  static const walletNetworks = {'solana', 'base', 'tron', 'bnb', 'arbitrum', 'ethereum', 'polygon', 'optimism'};

  /// The server's network names in "Received from Solana", back to the chain they name.
  static const _chains = {
    'Base': 'base',
    'Solana': 'solana',
    'Tron': 'tron',
    'BNB Chain': 'bnb',
    'Arbitrum': 'arbitrum',
    'Ethereum': 'ethereum',
    'Polygon': 'polygon',
    'Optimism': 'optimism',
    'Bitcoin': 'bitcoin',
    'NEAR': 'near',
  };

  static final _clock = DateFormat('HH:mm');
  static final _dayClock = DateFormat('d MMM, HH:mm');

  final ActivityItem item;
  final ActivityBadge badge;
  final String title;
  final String subtitle;

  /// What the row leads with: naira for a cash-out, dollars in or out for everything else.
  final String amount;

  /// The dollars beside the status, for a cash-out: "$50.00 · Paid".
  final String? dollars;
  final String statusText;
  final StatusTone tone;
  final ActivityOutcome outcome;

  /// "Cash out", "Deposit", "Sent", "Received" or "Refused".
  final String category;

  /// Label and value pairs, empty values left out.
  final List<(String, String)> facts;
  final List<ActivityStep> steps;

  /// The cash-out behind the row, so its live state and bank reference can be read.
  final String? cashOutId;

  /// The bank's own reference for a cash-out, such as a NIP session ID.
  final String? bankReference;

  /// Paid or refused by one of the owner's agents, for Activity's Agents filter.
  bool get isAgent => item.agentName != null;

  String get id => item.id;
  DateTime get date => item.at;
  bool get isMoving => outcome == ActivityOutcome.moving;
  bool get isIncoming => item.isIncoming;

  /// A NEAR transaction a receipt can point to.
  String? get txHash => item.txHash;

  String? fact(String label) => facts.where((fact) => fact.$1 == label).firstOrNull?.$2;

  static String time(DateTime at) => _dayClock.format(at.toLocal());

  /// A NEAR implicit account is 64 hex characters, which wraps over two lines. "c1df22…f924" is enough.
  static String readable(String name) {
    if (name.length != 64 || !RegExp(r'^[0-9a-fA-F]+$').hasMatch(name)) return name;
    return '${name.substring(0, 6)}…${name.substring(60)}';
  }

  factory ActivityLine.of(
    ActivityItem item, {
    Map<String, Institution> institutions = const {},
    String? bankReference,
  }) {
    final outcome = _outcome(item);
    final (statusText, tone) = _status(outcome, item.kind);
    final date = item.at;
    final party = readable(item.partyName);
    final title = item.agentName == null ? party : '${item.agentName} · $party';
    final dollarsMoved = item.usd == null ? null : Money.dollars(item.usd!);
    final institution = item.institution == null ? null : institutions[item.institution];
    final bankName = institution?.name;
    final provider = item.provider == null ? null : _provider(item.provider!);
    final headline = _headline(item);
    String join(List<String?> parts) => _join(date, parts);

    switch (item.kind) {
      case ActivityKind.deposit:
        final missing = outcome == ActivityOutcome.failed;
        final sentToken = item.token ?? _bankToken(item);
        final source = _depositSource(item);
        final chain = item.isBankDeposit ? 'your bank' : _chainName(item) ?? 'another chain';
        final sent = item.isBankDeposit
            ? ActivityStep('Paid from your bank', time(date), done: true)
            : ActivityStep('Sent on $chain', time(date), done: true);
        final ActivityBadge badge = item.isBankDeposit
            ? const NigerianBankBadge()
            : source == null
            ? const IncomingBadge()
            : SourceBadge(source);
        final amount = missing ? sentToken ?? headline : headline;
        final subtitle = join([item.seconds == null ? null : '${item.seconds}s']);
        ActivityLine line({
          required List<ActivityStep> steps,
          required List<(String, String)> facts,
          String? dollars,
        }) => ActivityLine(
          item: item,
          badge: badge,
          title: title,
          subtitle: subtitle,
          amount: amount,
          dollars: dollars,
          statusText: statusText,
          tone: tone,
          outcome: outcome,
          category: 'Deposit',
          facts: _filled(facts),
          steps: steps,
        );
        if (item.reason == 'bank_stopped') {
          return line(
            steps: [
              sent,
              const ActivityStep(
                'Stopped before your balance',
                "If you sent money, it's safe. Keep your bank receipt. $contactUs",
                done: false,
              ),
            ],
            facts: [('Status', 'Stopped'), ('Reference', item.refId)],
          );
        }
        if (missing && item.status == 'expired') {
          return line(
            steps: const [
              ActivityStep(
                notReceived,
                "Nothing arrived before this address closed. If you sent money, contact us and we'll sort it out.",
                done: false,
              ),
            ],
            facts: [('Status', statusText), ('Network', chain), ('Reference', item.refId)],
          );
        }
        if (missing && item.status == 'refunded') {
          return line(
            steps: [
              sent,
              const ActivityStep(
                'Sent back to you',
                'Your money is safe. Add it back to your balance from Home.',
                done: true,
              ),
            ],
            facts: [
              ('Status', 'Refunded to you'),
              ('You sent', sentToken ?? ''),
              ('Network', chain),
              ('Reference', item.refId),
            ],
          );
        }
        if (missing) {
          return line(
            steps: [sent, const ActivityStep(notReceived, contactUs, done: false)],
            facts: [
              ('Status', statusText),
              ('You sent', sentToken ?? ''),
              ('Network', chain),
              ('Reference', item.refId),
            ],
          );
        }
        return line(
          dollars: sentToken,
          steps: [
            sent,
            ActivityStep(
              'Delivered to your balance',
              time(date.add(Duration(seconds: item.seconds ?? 0))),
              done: outcome == ActivityOutcome.done,
            ),
          ],
          facts: [
            ('Status', statusText),
            ('You sent', sentToken ?? ''),
            ('Delivered', dollarsMoved ?? ''),
            ('Network', chain),
            ('Reference', item.refId),
          ],
        );

      case ActivityKind.transferIn || ActivityKind.transferOut:
        final incoming = item.kind == ActivityKind.transferIn;
        final network = item.partyName.split(' ').first.toLowerCase();
        final toWallet =
            !incoming &&
            item.nearAccount == null &&
            walletNetworks.contains(network) &&
            item.partyName.contains(' wallet ');
        return ActivityLine(
          item: item,
          badge: toWallet
              ? SourceBadge(
                  DepositSource(
                    tokenId: network == 'tron' || network == 'bnb' ? 'usdt' : 'usdc',
                    chainId: network,
                    group: DepositGroup.dollars,
                  ),
                )
              : PersonBadge(name: item.partyName, photoUrl: item.photoUrl, incoming: incoming),
          title: title,
          subtitle: join([item.handle == null ? null : '@${item.handle}']),
          amount: headline,
          statusText: statusText,
          tone: tone,
          outcome: outcome,
          category: incoming ? 'Received' : 'Sent',
          steps: [
            ActivityStep(
              incoming ? 'Received from ${item.partyName}' : 'Sent to ${item.partyName}',
              time(date),
              done: true,
            ),
          ],
          facts: _filled([
            ('Status', statusText),
            ('Amount', dollarsMoved ?? ''),
            (incoming ? 'From' : 'To', item.handle == null ? item.partyName : '@${item.handle}'),
            ('Reference', item.refId),
          ]),
        );

      case ActivityKind.refused:
        final why = _reason(item.reason);
        return ActivityLine(
          item: item,
          badge: BankBadge(name: item.partyName, logoKey: institution?.logoKey),
          title: title,
          subtitle: join([why]),
          amount: headline,
          statusText: statusText,
          tone: tone,
          outcome: outcome,
          category: 'Refused',
          steps: [
            ActivityStep('${item.agentName ?? 'An agent'} asked to pay ${item.partyName}', time(date), done: true),
            ActivityStep('Refused: $why', 'Nothing left your balance', done: false),
          ],
          facts: _filled([
            ('Status', 'Refused'),
            ('Asked for', headline),
            ('Why', why),
            ('Agent', item.agentName ?? ''),
            ('Reference', item.refId),
          ]),
        );

      case ActivityKind.payout || ActivityKind.unknown:
        final notStarted = item.reason == 'not_started';
        final refunded = outcome == ActivityOutcome.refunded;
        final paidBy = provider ?? 'the provider';
        final referenceLabel = item.localCurrency == 'NGN' ? 'NIP session ID' : 'Bank reference';
        return ActivityLine(
          item: item,
          badge: BankBadge(name: item.partyName, logoKey: institution?.logoKey),
          title: title,
          subtitle: notStarted
              ? join(["Didn't start, nothing moved"])
              : refunded
              ? join(['Not paid, refunded to you'])
              : join([provider, bankName, item.seconds == null ? null : '${item.seconds}s']),
          amount: refunded ? dollarsMoved ?? headline : headline,
          dollars: refunded || notStarted ? null : dollarsMoved,
          statusText: statusText,
          tone: tone,
          outcome: outcome,
          category: 'Cash out',
          steps: notStarted
              ? const [ActivityStep("Didn't start", 'Nothing left your balance', done: false)]
              : _payoutSteps(outcome, date, item.seconds, bankName, paidBy),
          facts: _filled([
            ('Status', statusText),
            ('They receive', headline),
            ('From your balance', notStarted ? 'Nothing moved' : dollarsMoved ?? ''),
            ('Paid out by', provider ?? ''),
            ('Bank', bankName ?? item.institution ?? ''),
            ('Account', item.last4 == null ? '' : '•••• ${item.last4}'),
            ('Agent', item.agentName ?? ''),
            (referenceLabel, bankReference ?? ''),
            ('Reference', item.refId),
          ]),
          cashOutId: item.kind == ActivityKind.payout ? item.refId : null,
          bankReference: bankReference,
        );
    }
  }

  static List<(String, String)> _filled(List<(String, String)> facts) => [
    for (final fact in facts)
      if (fact.$2.isNotEmpty) fact,
  ];

  /// A deposit the API calls refunded did not reach the balance, so it reads as not received.
  static ActivityOutcome _outcome(ActivityItem item) => switch (item.status) {
    'paid' || 'received' || 'sent' => ActivityOutcome.done,
    'refunded' => item.kind == ActivityKind.deposit ? ActivityOutcome.failed : ActivityOutcome.refunded,
    'refused' => ActivityOutcome.refused,
    'failed' || 'expired' => ActivityOutcome.failed,
    _ => ActivityOutcome.moving,
  };

  static (String, StatusTone) _status(ActivityOutcome outcome, ActivityKind kind) => switch (outcome) {
    ActivityOutcome.done => (
      kind == ActivityKind.deposit || kind == ActivityKind.transferIn
          ? 'Received'
          : kind == ActivityKind.transferOut
          ? 'Sent'
          : 'Paid',
      StatusTone.good,
    ),
    ActivityOutcome.moving => (kind == ActivityKind.deposit ? 'Arriving' : 'Sending', StatusTone.quiet),
    ActivityOutcome.refunded => ('Refunded', StatusTone.quiet),
    ActivityOutcome.refused => ('Refused', StatusTone.warning),
    ActivityOutcome.failed =>
      kind == ActivityKind.deposit ? (notReceived, StatusTone.warning) : ('Failed', StatusTone.danger),
  };

  static List<ActivityStep> _payoutSteps(
    ActivityOutcome outcome,
    DateTime date,
    int? seconds,
    String? bank,
    String provider,
  ) {
    final left = ActivityStep('Left your balance', time(date), done: true);
    final landed = time(date.add(Duration(seconds: seconds ?? 0)));
    return switch (outcome) {
      ActivityOutcome.done => [
        left,
        ActivityStep('Paid into ${bank ?? 'the account'} by $provider', landed, done: true),
      ],
      ActivityOutcome.refunded => [
        left,
        ActivityStep(
          "The bank payment didn't go through",
          "$provider couldn't pay. Nothing reached the account.",
          done: false,
        ),
        const ActivityStep('Back in your balance', 'Refunded in full', done: true),
      ],
      ActivityOutcome.failed => [left, ActivityStep("$provider couldn't pay", landed, done: false)],
      ActivityOutcome.refused => [const ActivityStep('Refused', 'Nothing left your balance', done: false)],
      ActivityOutcome.moving => [
        left,
        ActivityStep('Paying out with $provider', 'Usually under a minute', done: false),
      ],
    };
  }

  static String _reason(String? code) => switch (code) {
    'over_daily_cap' => 'over daily cap',
    'over_per_payout_cap' => 'over per-payout cap',
    'corridor_not_allowed' => 'country not allowed',
    'not_saved_account' => 'not a saved account',
    'provider_failed' => 'provider failed',
    'expired' => 'expired',
    _ => 'over your limits',
  };

  static String _provider(String id) => id == 'mock' ? 'Sandbox' : '${id[0].toUpperCase()}${id.substring(1)}';

  /// The amount as the row leads with it: local money for a cash-out, dollars in or out for everything else.
  static String _headline(ActivityItem item) {
    final dollars = item.usd == null ? '' : Money.dollars(item.usd!);
    switch (item.kind) {
      case ActivityKind.deposit || ActivityKind.transferIn:
        return '+$dollars';
      case ActivityKind.transferOut:
        return '−$dollars';
      case ActivityKind.payout || ActivityKind.refused || ActivityKind.unknown:
        final amount = item.localAmount;
        final currency = item.localCurrency;
        if (amount == null || currency == null) return dollars;
        return local(amount, currency);
    }
  }

  /// "₦68,816" from "68816.00" and "NGN", in whole units as the iPhone shows them.
  static String local(String amount, String currency) {
    final whole = LocalMoney.hundredths(amount) ~/ 100;
    final symbol = currency == 'USD'
        ? r'$'
        : PayoutCountry.values.where((country) => country.currency == currency).firstOrNull?.symbol;
    if (symbol == null) return '$currency ${Money.grouped(whole)}';
    return '$symbol${symbol.length > 1 ? ' ' : ''}${Money.grouped(whole)}';
  }

  /// A bank deposit reads as the naira paid in: "₦50,000".
  static String? _bankToken(ActivityItem item) {
    if (!item.isBankDeposit || item.localAmount == null || item.localCurrency == null) return null;
    return local(item.localAmount!, item.localCurrency!);
  }

  static String? _chainName(ActivityItem item) {
    const prefix = 'Received from ';
    if (!item.partyName.startsWith(prefix)) return null;
    return item.partyName.substring(prefix.length);
  }

  /// "Received from Solana" with "200 USDC" is USDC on Solana, for the coin-and-network badge.
  static DepositSource? _depositSource(ActivityItem item) {
    if (item.isBankDeposit) return null;
    final name = _chainName(item);
    final token = item.token?.split(' ').last;
    if (name == null || token == null || token.isEmpty) return null;
    final chain = _chains[name] ?? name.toLowerCase();
    return DepositSource(tokenId: token.toLowerCase(), chainId: chain, group: DepositGroup.dollars);
  }

  static String _join(DateTime date, List<String?> parts) => [
    _clock.format(date.toLocal()),
    for (final part in parts)
      if (part != null && part.isNotEmpty) part,
  ].join(' · ');

  @override
  List<Object?> get props => [item, bankReference];
}
