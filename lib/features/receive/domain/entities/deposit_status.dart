import 'package:equatable/equatable.dart';

/// Where a deposit is: seen on its chain, moving to the balance, in the balance, or not coming.
enum DepositStage {
  waiting,
  seen,
  underpaid,
  bridging,
  landed,
  refunded,
  expired,
  failed;

  static DepositStage read(String? value) => switch (value) {
    'seen' => seen,
    'underpaid' => underpaid,
    'bridging' => bridging,
    'landed' => landed,
    'refunded' => refunded,
    'expired' => expired,
    'failed' => failed,
    _ => waiting,
  };

  bool get isFinal => this == landed || index >= refunded.index;

  /// The money will not reach the balance as it stands: too little was sent, or it was returned, timed out or failed.
  bool get isNotComing => this == underpaid || index >= refunded.index;

  /// Seen on its chain or further along, failures included.
  bool get isSeen => this != waiting && this != expired;
}

final class DepositStatus extends Equatable {
  const DepositStatus({
    required this.stage,
    this.received,
    this.landed,
    this.seenAt,
    this.bridgingAt,
    this.reportedUsed = false,
  });

  final DepositStage stage;

  /// In the source token.
  final String? received;

  /// Dollars credited to the balance.
  final String? landed;
  final DateTime? seenAt;
  final DateTime? bridgingAt;
  final bool reportedUsed;

  /// An address takes one transfer: a second one is lost. Once anything reached it, it is never shown again.
  bool get addressUsedUp => reportedUsed || stage.isSeen || received != null || seenAt != null;

  @override
  List<Object?> get props => [stage, received, landed, seenAt, bridgingAt, reportedUsed];
}
