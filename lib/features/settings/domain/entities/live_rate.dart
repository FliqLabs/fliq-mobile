import 'package:equatable/equatable.dart';

/// `GET /rates/usdc/{currency}`: what $1 pays out after fees, and the references to compare it with.
final class LiveRate extends Equatable {
  const LiveRate({
    required this.currency,
    required this.rate,
    required this.beforeFees,
    required this.provider,
    this.official,
    this.p2p,
    this.change24h,
  });

  factory LiveRate.fromJson(Map<String, dynamic> json) {
    double? number(Object? value) => switch (value) {
      final num n => n.toDouble(),
      final String s => double.tryParse(s),
      _ => null,
    };
    double? reference(Object? value) => value is Map<String, dynamic> ? number(value['rate']) : null;
    return LiveRate(
      currency: (json['currency'] as String? ?? 'ngn').toUpperCase(),
      rate: number(json['rate']) ?? 0,
      beforeFees: number(json['rate_before_fees']) ?? 0,
      provider: json['provider'] as String? ?? '',
      official: reference(json['official']),
      p2p: reference(json['p2p']),
      change24h: number(json['change_24h']),
    );
  }

  final String currency;
  final double rate;
  final double beforeFees;
  final String provider;
  final double? official;
  final double? p2p;

  /// A fraction: 0.012 is 1.2%.
  final double? change24h;

  String get symbol => currency == 'KES' ? 'KSh' : '₦';

  /// The provider's name, capitalised as the iPhone shows it. The sandbox provider reads "Sandbox".
  String get providerName => switch (provider) {
    'mock' => 'Sandbox',
    '' => '',
    _ => provider[0].toUpperCase() + provider.substring(1),
  };

  /// Two decimals with thousands commas: 1,452.30.
  static String twoPlaces(double value) {
    final fixed = value.toStringAsFixed(2);
    final dot = fixed.indexOf('.');
    final whole = fixed.substring(0, dot).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
    return '$whole${fixed.substring(dot)}';
  }

  @override
  List<Object?> get props => [currency, rate, beforeFees, provider, official, p2p, change24h];
}
