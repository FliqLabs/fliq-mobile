import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';

import '../../../../core/format/money.dart';

/// `GET /referrals`: the user's invite code and link, what inviting has earned, and the friends they brought in.
/// Rewards are points; the `*Usd` fields are what the dollar rewards paid before 23 December 2026 and read 0.00 since.
final class ReferralOverview extends Equatable {
  const ReferralOverview({
    required this.enabled,
    required this.code,
    required this.link,
    required this.inviterUsd,
    required this.friendUsd,
    required this.inviterPoints,
    required this.friendPoints,
    required this.qualifyUsd,
    required this.windowDays,
    required this.invited,
    required this.qualified,
    required this.earnedUsd,
    required this.thisMonthUsd,
    required this.points,
    required this.thisMonthPoints,
    required this.totalPoints,
    required this.friends,
    required this.inviter,
    required this.canSetInviter,
  });

  factory ReferralOverview.fromJson(Map<String, dynamic> json) => ReferralOverview(
    enabled: json['enabled'] as bool? ?? false,
    code: json['code'] as String?,
    link: json['link'] as String?,
    inviterUsd: json['inviter_usd'] as String? ?? '0.00',
    friendUsd: json['friend_usd'] as String? ?? '0.00',
    inviterPoints: json['inviter_points'] as int? ?? 0,
    friendPoints: json['friend_points'] as int? ?? 0,
    qualifyUsd: json['qualify_usd'] as String? ?? '0.00',
    windowDays: json['window_days'] as int? ?? 0,
    invited: json['invited'] as int? ?? 0,
    qualified: json['qualified'] as int? ?? 0,
    earnedUsd: json['earned_usd'] as String? ?? '0.00',
    thisMonthUsd: json['this_month_usd'] as String? ?? '0.00',
    points: json['points'] as int? ?? 0,
    thisMonthPoints: json['this_month_points'] as int? ?? 0,
    totalPoints: json['total_points'] as int? ?? 0,
    friends: [
      for (final item in (json['friends'] as List<dynamic>? ?? const []).cast<Map<String, dynamic>>())
        ReferralFriend.fromJson(item),
    ],
    inviter: switch (json['inviter']) {
      final Map<String, dynamic> person => ReferralPerson.fromJson(person),
      _ => null,
    },
    canSetInviter: json['can_set_inviter'] as bool? ?? false,
  );

  final bool enabled;
  final String? code;
  final String? link;
  final String inviterUsd;
  final String friendUsd;

  /// Points per friend who makes their first move, and what the friend gets. Doubled on fliq Plus.
  final int inviterPoints;
  final int friendPoints;
  final String qualifyUsd;
  final int windowDays;
  final int invited;
  final int qualified;
  final String earnedUsd;
  final String thisMonthUsd;

  /// Points inviting has earned, all time and this month, and the whole balance from everything.
  final int points;
  final int thisMonthPoints;
  final int totalPoints;
  final List<ReferralFriend> friends;
  final ReferralPerson? inviter;
  final bool canSetInviter;

  Uri? get url => link == null ? null : Uri.tryParse(link!);

  /// The link as people read it, without the scheme.
  String? get shownLink => link?.replaceFirst('https://', '');

  /// "$5" rather than "$5.00" in headlines.
  static String whole(String usd) {
    final cents = Money.cents(usd);
    return cents % 100 == 0 ? '\$${Money.grouped(cents ~/ 100)}' : Money.dollars(usd);
  }

  @override
  List<Object?> get props => [
    enabled,
    code,
    link,
    inviterUsd,
    friendUsd,
    inviterPoints,
    friendPoints,
    qualifyUsd,
    windowDays,
    invited,
    qualified,
    earnedUsd,
    thisMonthUsd,
    points,
    thisMonthPoints,
    totalPoints,
    friends,
    inviter,
    canSetInviter,
  ];
}

/// "1 point", "100 points".
abstract final class Points {
  static String label(int count) => count == 1 ? '1 point' : '${Money.grouped(count)} points';
}

final class ReferralPerson extends Equatable {
  const ReferralPerson({this.name, this.displayName, this.photoUrl});

  factory ReferralPerson.fromJson(Map<String, dynamic> json) => ReferralPerson(
    name: json['name'] as String?,
    displayName: json['display_name'] as String?,
    photoUrl: json['photo_url'] as String?,
  );

  final String? name;
  final String? displayName;
  final String? photoUrl;

  String get shownName => displayName ?? (name == null ? 'A friend' : '@$name');

  @override
  List<Object?> get props => [name, displayName, photoUrl];
}

enum ReferralStatus {
  joined,
  qualified,
  paid,
  refused,
  expired;

  static ReferralStatus read(String? wire) => values.asNameMap()[wire] ?? joined;
}

final class ReferralFriend extends Equatable {
  const ReferralFriend({
    required this.person,
    required this.status,
    required this.joinedAt,
    required this.earnedUsd,
    required this.points,
  });

  factory ReferralFriend.fromJson(Map<String, dynamic> json) => ReferralFriend(
    person: ReferralPerson.fromJson(json),
    status: ReferralStatus.read(json['status'] as String?),
    joinedAt: DateTime.tryParse(json['joined_at'] as String? ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0),
    earnedUsd: json['earned_usd'] as String? ?? '0.00',
    points: json['points'] as int? ?? 0,
  );

  final ReferralPerson person;
  final ReferralStatus status;
  final DateTime joinedAt;
  final String earnedUsd;
  final int points;

  /// "Joined 2 days ago. Points when they move $5."
  String statusLine(String qualifyUsd, {DateTime? now}) => switch (status) {
    ReferralStatus.joined =>
      'Joined ${Relative.named(joinedAt, now: now)}. Points when they move ${ReferralOverview.whole(qualifyUsd)}.',
    ReferralStatus.qualified => 'Adding points',
    ReferralStatus.paid => 'Points added',
    ReferralStatus.refused => 'Not counted',
    ReferralStatus.expired => "Didn't get going in time",
  };

  @override
  List<Object?> get props => [person, status, joinedAt, earnedUsd, points];
}

/// `PUT /referrals/inviter` and `GET /referrals/{code}`: who the code belongs to and what the friend earns.
final class ReferralJoined extends Equatable {
  const ReferralJoined({
    required this.inviter,
    required this.friendUsd,
    required this.friendPoints,
    required this.qualifyUsd,
  });

  factory ReferralJoined.fromJson(Map<String, dynamic> json) => ReferralJoined(
    inviter: ReferralPerson.fromJson(json['inviter'] as Map<String, dynamic>? ?? const {}),
    friendUsd: json['friend_usd'] as String? ?? '0.00',
    friendPoints: json['friend_points'] as int? ?? 0,
    qualifyUsd: json['qualify_usd'] as String? ?? '0.00',
  );

  final ReferralPerson inviter;
  final String friendUsd;
  final int friendPoints;
  final String qualifyUsd;

  @override
  List<Object?> get props => [inviter, friendUsd, friendPoints, qualifyUsd];
}

/// An invite link: `https://fliq.cash/i/{code}` or `fliq://invite/{code}`. The code is the inviter's fliq name.
final class InviteLink extends Equatable {
  const InviteLink._(this.code);

  static final _allowed = RegExp(r'^[a-z0-9_-]{1,64}$');

  final String code;

  static InviteLink? fromCode(String code) {
    final lower = code.toLowerCase();
    return _allowed.hasMatch(lower) ? InviteLink._(lower) : null;
  }

  static InviteLink? parse(Uri url) {
    var parts = url.pathSegments.where((part) => part.isNotEmpty).toList();
    switch (url.scheme.toLowerCase()) {
      case 'fliq':
        if (url.host.toLowerCase() != 'invite') return null;
      case 'https':
        final host = url.host.toLowerCase();
        if ((host != 'fliq.cash' && host != 'www.fliq.cash') || parts.firstOrNull?.toLowerCase() != 'i') return null;
        parts = parts.sublist(1);
      default:
        return null;
    }
    return parts.length == 1 ? fromCode(parts.single) : null;
  }

  /// A code typed or pasted by hand: a bare name, or a whole link.
  static InviteLink? typed(String text) {
    final trimmed = text.trim();
    final url = Uri.tryParse(trimmed);
    if (url != null && url.hasScheme) return parse(url);
    return fromCode(trimmed.startsWith('@') ? trimmed.substring(1) : trimmed);
  }

  @override
  List<Object?> get props => [code];
}

/// "today", "yesterday", "3 days ago", or the date once it is further back.
abstract final class Relative {
  static String named(DateTime at, {DateTime? now}) {
    final today = now ?? DateTime.now();
    final days = DateTime(today.year, today.month, today.day).difference(DateTime(at.year, at.month, at.day)).inDays;
    return switch (days) {
      <= 0 => 'today',
      1 => 'yesterday',
      < 7 => '$days days ago',
      < 14 => 'last week',
      _ => 'on ${DateFormat('d MMM', 'en_US').format(at)}',
    };
  }
}
