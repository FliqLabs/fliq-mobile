import 'package:equatable/equatable.dart';

enum CashOutStage {
  created,
  authorized,
  funding,
  withProvider,
  payingOut,
  settled,
  refunding,
  refunded,
  failed,
  expired;

  static CashOutStage read(String value) => switch (value) {
    'created' => created,
    'authorized' => authorized,
    'funding' => funding,
    'with_provider' => withProvider,
    'paying_out' => payingOut,
    'settled' => settled,
    'refunding' => refunding,
    'refunded' => refunded,
    'failed' => failed,
    'expired' => expired,
    _ => created,
  };

  bool get isFinal => this == settled || this == refunded || this == failed || this == expired;
}

/// What the person is told about a cash-out.
enum CashOutPhase { moving, paid, returning, refunded, failed }

/// `GET /money/cash-outs/{id}`. Only a bank reference counts as paid on the receipt.
final class CashOut extends Equatable {
  const CashOut({required this.id, required this.stage, this.reference});

  final String id;
  final CashOutStage stage;

  /// The bank's own reference for the transfer, such as a NIP session ID, once paid.
  final String? reference;

  CashOutPhase get phase => switch (stage) {
    CashOutStage.settled => CashOutPhase.paid,
    CashOutStage.refunding => CashOutPhase.returning,
    CashOutStage.refunded => CashOutPhase.refunded,
    CashOutStage.failed || CashOutStage.expired => CashOutPhase.failed,
    _ => CashOutPhase.moving,
  };

  @override
  List<Object?> get props => [id, stage, reference];
}
