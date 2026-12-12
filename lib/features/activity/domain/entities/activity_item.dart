import 'package:equatable/equatable.dart';

enum ActivityKind {
  payout,
  deposit,
  transferIn,
  transferOut,
  refused;

  static ActivityKind read(String value) => switch (value) {
    'payout' => payout,
    'deposit' => deposit,
    'transfer_in' => transferIn,
    'transfer_out' => transferOut,
    _ => refused,
  };
}

final class ActivityItem extends Equatable {
  const ActivityItem({
    required this.id,
    required this.kind,
    required this.status,
    required this.at,
    required this.partyName,
    this.nearAccount,
    this.institution,
    this.last4,
    this.photoUrl,
    this.usd,
    this.nairaAmount,
  });

  static const _stopped = {'refused', 'refunded', 'failed', 'expired'};

  final String id;
  final ActivityKind kind;
  final String status;
  final DateTime at;
  final String partyName;
  final String? nearAccount;
  final String? institution;
  final String? last4;
  final String? photoUrl;
  final String? usd;
  final int? nairaAmount;

  bool get isIncoming => kind == ActivityKind.deposit || kind == ActivityKind.transferIn;

  bool get isStopped => _stopped.contains(status);

  bool get isWithPerson => (kind == ActivityKind.transferIn || kind == ActivityKind.transferOut) && handle != null;

  String? get handle => nearAccount?.split('.').first;

  @override
  List<Object?> get props => [
    id,
    kind,
    status,
    at,
    partyName,
    nearAccount,
    institution,
    last4,
    photoUrl,
    usd,
    nairaAmount,
  ];
}

final class ActivityPage extends Equatable {
  const ActivityPage({required this.items, this.nextCursor});

  final List<ActivityItem> items;
  final String? nextCursor;

  @override
  List<Object?> get props => [items, nextCursor];
}
