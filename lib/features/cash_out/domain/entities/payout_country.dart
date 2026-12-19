/// A country fliq cashes out to, as the iPhone offers them. The name is the API's `country` code.
enum PayoutCountry {
  ng(name: 'Nigeria', currency: 'NGN', symbol: '₦', flag: '🇳🇬', minDigits: 10, maxDigits: 10),
  ke(name: 'Kenya', currency: 'KES', symbol: 'KSh', flag: '🇰🇪', minDigits: 10, maxDigits: 14),
  ug(name: 'Uganda', currency: 'UGX', symbol: 'USh', flag: '🇺🇬', minDigits: 9, maxDigits: 12),
  tz(name: 'Tanzania', currency: 'TZS', symbol: 'TSh', flag: '🇹🇿', minDigits: 9, maxDigits: 16),
  rw(name: 'Rwanda', currency: 'RWF', symbol: 'FRw', flag: '🇷🇼', minDigits: 9, maxDigits: 12);

  const PayoutCountry({
    required this.name,
    required this.currency,
    required this.symbol,
    required this.flag,
    required this.minDigits,
    required this.maxDigits,
  });

  final String name;
  final String currency;
  final String symbol;
  final String flag;

  /// NUBAN numbers are exactly 10 digits. Kenyan accounts run longer, and mobile money takes a phone number.
  final int minDigits;
  final int maxDigits;

  String get code => toString().split('.').last;

  bool takes(String number) => number.length >= minDigits && number.length <= maxDigits;

  static PayoutCountry of(String? code) => values.where((country) => country.code == code).firstOrNull ?? ng;
}
