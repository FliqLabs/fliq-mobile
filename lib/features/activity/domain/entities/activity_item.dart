import 'package:equatable/equatable.dart';

import '../../../../core/format/fliq_handle.dart';

enum ActivityKind {
  payout,
  deposit,
  transferIn,
  transferOut,
  refused,
  unknown;

  static ActivityKind read(String value) => switch (value) {
    'payout' => payout,
    'deposit' => deposit,
    'transfer_in' => transferIn,
    'transfer_out' => transferOut,
    'refused' => refused,
    _ => unknown,
  };

  String get wire => switch (this) {
    payout => 'payout',
    deposit => 'deposit',
    transferIn => 'transfer_in',
    transferOut => 'transfer_out',
    refused => 'refused',
    unknown => 'unknown',
  };
}

/// One row of `GET /activity`: everything that moved money for the person, newest first.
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
    this.provider,
    this.agentName,
    this.localAmount,
    this.localCurrency,
    this.token,
    this.seconds,
    this.reason,
    String? refId,
    this.txHash,
  }) : refId = refId ?? id;

  /// The name the server gives a deposit paid from a Nigerian bank, which the row draws with the Nigerian flag.
  static const bankPartyName = 'From your bank';

  static const _stopped = {'refused', 'refunded', 'failed', 'expired'};

  final String id;
  final ActivityKind kind;
  final String status;
  final DateTime at;
  final String partyName;
  final String? nearAccount;

  /// The bank or mobile money code of a cash-out.
  final String? institution;
  final String? last4;
  final String? photoUrl;

  /// Dollars that left or reached the balance, as the API's decimal text.
  final String? usd;

  /// Whole naira of a cash-out or a bank deposit.
  final int? nairaAmount;
  final String? provider;
  final String? agentName;

  /// The local currency amount of a cash-out or a bank deposit, as decimal text, and its currency code.
  final String? localAmount;
  final String? localCurrency;

  /// What was sent from another chain, such as "200 USDC".
  final String? token;

  /// How long it took, once it landed.
  final int? seconds;
  final String? reason;

  /// The cash-out, deposit, transfer or refusal behind the row.
  final String refId;

  /// The NEAR transaction behind a transfer, for the receipt.
  final String? txHash;

  bool get isIncoming => kind == ActivityKind.deposit || kind == ActivityKind.transferIn;

  bool get isStopped => _stopped.contains(status);

  bool get isPending => status == 'pending';

  bool get isWithPerson => (kind == ActivityKind.transferIn || kind == ActivityKind.transferOut) && handle != null;

  bool get isBankDeposit => kind == ActivityKind.deposit && partyName == bankPartyName;

  String? get handle => FliqHandle.orNull(nearAccount);

  ActivityItem withStatus(String status) => ActivityItem(
    id: id,
    kind: kind,
    status: status,
    at: at,
    partyName: partyName,
    nearAccount: nearAccount,
    institution: institution,
    last4: last4,
    photoUrl: photoUrl,
    usd: usd,
    nairaAmount: nairaAmount,
    provider: provider,
    agentName: agentName,
    localAmount: localAmount,
    localCurrency: localCurrency,
    token: token,
    seconds: seconds,
    reason: reason,
    refId: refId,
    txHash: txHash,
  );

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
    provider,
    agentName,
    localAmount,
    localCurrency,
    token,
    seconds,
    reason,
    refId,
    txHash,
  ];
}

final class ActivityPage extends Equatable {
  const ActivityPage({required this.items, this.nextCursor});

  final List<ActivityItem> items;
  final String? nextCursor;

  @override
  List<Object?> get props => [items, nextCursor];
}
