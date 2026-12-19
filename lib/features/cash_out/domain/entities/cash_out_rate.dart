import 'package:equatable/equatable.dart';

/// The best after-fee rate for a currency right now. Only for the estimate under the amount: what lands is the quote's.
final class CashOutRate extends Equatable {
  const CashOutRate({required this.currency, required this.perDollarE4});

  final String currency;

  /// Local units per dollar, in ten thousandths.
  final int perDollarE4;

  /// Roughly what [cents] lands as, in whole local units, rounded down.
  int localFor(int cents) => perDollarE4 <= 0 ? 0 : cents * perDollarE4 ~/ 1000000;

  /// The dollars, in cents, that land at least [local] whole units, rounded up.
  int centsFor(int local) => perDollarE4 <= 0 ? 0 : (local * 1000000 + perDollarE4 - 1) ~/ perDollarE4;

  @override
  List<Object?> get props => [currency, perDollarE4];
}
