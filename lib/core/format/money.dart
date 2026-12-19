import 'package:intl/intl.dart';

abstract final class Money {
  static final _dollars = NumberFormat('#,##0.00', 'en_US');
  static final _whole = NumberFormat('#,##0', 'en_US');

  static String dollars(String decimal) => '\$${amount(decimal)}';

  static String amount(String decimal) => _dollars.format(double.tryParse(decimal) ?? 0);

  static String naira(double amount) => '₦${_whole.format(amount.round())}';
}
