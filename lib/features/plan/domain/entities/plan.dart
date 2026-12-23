import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';

import '../../../../core/format/money.dart';
import '../../../pay/domain/entities/dollar_send.dart';

/// `GET /plan`: covered sends left, points, and what fliq Plus offers. fliq pays the network fee on a few sends a
/// month; after those each send carries [feeUsd]. Plus is one payment for a month of covered sends and double points.
final class PlanOverview extends Equatable {
  const PlanOverview({
    required this.enabled,
    required this.kind,
    required this.coveredSends,
    required this.coveredSendsLeft,
    required this.resetsAt,
    required this.endsAt,
    required this.pending,
    required this.feeUsd,
    required this.points,
    required this.plus,
    required this.free,
    required this.history,
  });

  final bool enabled;
  final PlanKind kind;
  final int coveredSends;
  final int coveredSendsLeft;
  final DateTime? resetsAt;
  final DateTime? endsAt;

  /// A Plus payment is approved and not yet confirmed.
  final bool pending;
  final String feeUsd;
  final PlanPoints points;
  final PlusOffer plus;
  final FreeAllowance free;
  final List<PointsAward> history;

  bool get isPlus => kind == PlanKind.plus;

  /// On Plus, or the payment for it is landing: the app treats both as a member.
  bool get isOn => isPlus || pending;

  /// "$9.99" for the button and the small print.
  String get price => Money.dollars(plus.priceUsd);

  /// "3 of 5 free sends left", or on Plus "47 of 50 covered sends left".
  String get sendsLine => '$coveredSendsLeft of $coveredSends ${isPlus ? 'covered' : 'free'} sends left';

  /// The Settings row: what the plan is doing for this person right now.
  String get settingsLabel {
    if (pending) return 'Starting';
    if (isPlus && endsAt != null) return 'On until ${dayMonth(endsAt!)}';
    return '$coveredSendsLeft free sends left';
  }

  /// The sheet's button: a first month, or another one on top.
  String get buyLabel => isOn ? 'Add another ${plus.days} days · $price' : 'Get fliq Plus · $price';

  /// "50 sends for 30 days": the confirm's row for a Plus payment.
  String get covers => '${plus.coveredSends} sends for ${plus.days} days';

  /// Why a send to a person or wallet carries a fee this time: the covered sends are used up. Null when nothing is
  /// owed, or for a bank payment, which has its own rate.
  String? feeNote(DollarSendDraft draft) {
    if (!enabled || draft.receiveCurrency != 'USD' || Money.cents(draft.feeUsd) <= 0) return null;
    return 'Your $coveredSends covered sends are used up for now. fliq Plus covers ${plus.coveredSends} a month.';
  }

  /// "Jan 22", in the phone's time zone.
  static String dayMonth(DateTime at) => DateFormat.MMMd('en_US').format(at.toLocal());

  /// "150 points" or "1 point".
  static String pointsWords(int count) => count == 1 ? '1 point' : '${Money.grouped(count)} points';

  @override
  List<Object?> get props => [
    enabled,
    kind,
    coveredSends,
    coveredSendsLeft,
    resetsAt,
    endsAt,
    pending,
    feeUsd,
    points,
    plus,
    free,
    history,
  ];
}

enum PlanKind { free, plus }

final class PlanPoints extends Equatable {
  const PlanPoints({required this.balance, required this.thisMonth, required this.multiplier});

  final int balance;
  final int thisMonth;
  final int multiplier;

  @override
  List<Object?> get props => [balance, thisMonth, multiplier];
}

final class PlusOffer extends Equatable {
  const PlusOffer({
    required this.priceUsd,
    required this.coveredSends,
    required this.days,
    required this.pointsMultiplier,
  });

  final String priceUsd;
  final int coveredSends;
  final int days;
  final int pointsMultiplier;

  @override
  List<Object?> get props => [priceUsd, coveredSends, days, pointsMultiplier];
}

final class FreeAllowance extends Equatable {
  const FreeAllowance({required this.coveredSends, required this.days});

  final int coveredSends;
  final int days;

  @override
  List<Object?> get props => [coveredSends, days];
}

final class PointsAward extends Equatable {
  const PointsAward({required this.points, required this.kind, required this.note, required this.at});

  final int points;
  final String kind;
  final String? note;
  final DateTime at;

  @override
  List<Object?> get props => [points, kind, note, at];
}

/// `POST /plan/plus`: the payment that buys Plus, approved like any send, and the plan it buys.
final class PlusPurchase extends Equatable {
  const PlusPurchase({required this.draft, required this.planId});

  final DollarSendDraft draft;
  final String planId;

  @override
  List<Object?> get props => [draft, planId];
}
