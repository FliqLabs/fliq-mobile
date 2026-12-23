import 'package:equatable/equatable.dart';

/// A live payout rate for one of the corridors fliq sends money to, as Home's rate pill quotes it.
final class HomeRate extends Equatable {
  const HomeRate({required this.currency, required this.perDollar});

  /// The corridors fliq sends money to, in the order the pill walks through them while dollars are shown.
  static const pillCurrencies = ['ngn', 'kes', 'ghs'];

  /// Lowercase ISO code: ngn, kes, ghs.
  final String currency;

  /// Local units for one dollar.
  final double perDollar;

  String get symbol => symbolFor(currency);

  static String symbolFor(String currency) => switch (currency.toLowerCase()) {
    'ngn' => '₦',
    'kes' => 'KSh',
    'ghs' => 'GH₵',
    'ugx' => 'USh',
    'tzs' => 'TSh',
    'rwf' => 'FRw',
    'zmw' => 'ZK',
    final other => other.toUpperCase(),
  };

  @override
  List<Object?> get props => [currency, perDollar];
}
