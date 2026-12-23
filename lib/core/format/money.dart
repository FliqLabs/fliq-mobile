import 'package:intl/intl.dart';

abstract final class Money {
  static final _whole = NumberFormat('#,##0', 'en_US');
  static final _decimal = RegExp(r'^-?(\d+)(?:\.(\d*))?$');

  /// "$1,234.50" from the API's decimal text, rounded to the cent.
  static String dollars(String decimal) => '\$${amount(decimal)}';

  /// "1,234.50" from the API's decimal text, rounded to the cent. Read from its text, so no double touches it.
  static String amount(String decimal) {
    final cents = Money.cents(decimal).abs();
    return '${_whole.format(cents ~/ 100)}.${(cents % 100).toString().padLeft(2, '0')}';
  }

  /// "12.345" is 1235 cents, "-5" is -500. Anything else is 0.
  static int cents(String decimal) {
    final text = decimal.trim();
    final match = _decimal.firstMatch(text);
    if (match == null) return 0;
    final fraction = (match.group(2) ?? '').padRight(3, '0');
    final thousandths = int.parse(match.group(1)!) * 1000 + int.parse(fraction.substring(0, 3));
    final cents = (thousandths + 5) ~/ 10;
    return text.startsWith('-') ? -cents : cents;
  }

  /// Whole cents from the API's decimal text, rounded down: a fraction of a cent can't be moved on its own.
  static int wholeCents(String decimal) {
    final match = _decimal.firstMatch(decimal.trim());
    if (match == null || decimal.trim().startsWith('-')) return 0;
    final fraction = (match.group(2) ?? '').padRight(2, '0').substring(0, 2);
    return int.parse(match.group(1)!) * 100 + int.parse(fraction);
  }

  /// "1,234.50" from whole cents.
  static String fromCents(int cents) =>
      '${_whole.format(cents.abs() ~/ 100)}.${(cents.abs() % 100).toString().padLeft(2, '0')}';

  /// Whole units with thousands separators: 68816 is "68,816".
  static String grouped(int whole) => _whole.format(whole);

  static String naira(double amount) => '₦${_whole.format(amount.round())}';

  static final _twoPlaces = NumberFormat('#,##0.00', 'en_US');

  /// A payout rate as the iPhone's `Money.rate`: the currency's symbol and two decimals, "₦1,500.50".
  static String rate(double perDollar, String symbol) => '$symbol${_twoPlaces.format(perDollar)}';
}
