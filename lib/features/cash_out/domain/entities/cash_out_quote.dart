import 'package:equatable/equatable.dart';

import '../../../../core/passkey/approval.dart';

/// A drafted cash-out: the API opened the payout and drafted the dollar send that funds it. Nothing moves until the
/// passkey approves it, and a draft that is never approved moves nothing.
final class CashOutQuote extends Equatable {
  const CashOutQuote({
    required this.sendId,
    required this.cashOutId,
    required this.toName,
    required this.usdCents,
    required this.feeCents,
    required this.receiveHundredths,
    required this.currency,
    required this.approval,
  });

  final String sendId;
  final String? cashOutId;
  final String toName;
  final int usdCents;

  /// The payout partner's fee, on top of [usdCents].
  final int feeCents;

  /// What the account receives, in hundredths of [currency].
  final int receiveHundredths;
  final String currency;
  final Approval approval;

  /// Dollars that leave the balance.
  int get totalCents => usdCents + feeCents;

  /// Local units per dollar after fees, in ten thousandths.
  int get rateE4 => usdCents <= 0 ? 0 : receiveHundredths * 10000 ~/ usdCents;

  /// The fee in the account's currency, in hundredths, at the quoted rate.
  int get feeHundredths => usdCents <= 0 ? 0 : feeCents * receiveHundredths ~/ usdCents;

  CashOutQuote withApproval(Approval approval) => CashOutQuote(
    sendId: sendId,
    cashOutId: cashOutId,
    toName: toName,
    usdCents: usdCents,
    feeCents: feeCents,
    receiveHundredths: receiveHundredths,
    currency: currency,
    approval: approval,
  );

  @override
  List<Object?> get props => [sendId, cashOutId, toName, usdCents, feeCents, receiveHundredths, currency, approval];
}
