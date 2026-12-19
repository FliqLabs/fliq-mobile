import 'package:intl/intl.dart';

/// Money as whole integers, never doubles: dollars in cents, local currency in hundredths, and a rate in ten
/// thousandths of a local unit per dollar.
abstract final class LocalMoney {
  static final _whole = NumberFormat('#,##0', 'en_US');
  static final _decimal = RegExp(r'^(\d+)(?:\.(\d*))?$');

  /// "29954.3" is 2995430. Anything else is 0.
  static int hundredths(String decimal) {
    final match = _decimal.firstMatch(decimal.trim());
    if (match == null) return 0;
    final fraction = (match.group(2) ?? '').padRight(2, '0').substring(0, 2);
    return int.parse(match.group(1)!) * 100 + int.parse(fraction);
  }

  /// A rate such as 1497.716 is 14977160. Read from its text, so no double arithmetic touches it.
  static int rateE4(Object? value) {
    final match = _decimal.firstMatch('$value'.trim());
    if (match == null) return 0;
    final fraction = (match.group(2) ?? '').padRight(4, '0').substring(0, 4);
    return int.parse(match.group(1)!) * 10000 + int.parse(fraction);
  }

  /// Whole local units, as the iPhone shows them: "₦30,400".
  static String whole(String symbol, int hundredths) => '$symbol${_whole.format((hundredths + 50) ~/ 100)}';

  /// "₦1,497.71" for a rate held in ten thousandths.
  static String rate(String symbol, int rateE4) => _twoPlaces(symbol, rateE4 ~/ 100);

  /// Fees can be under one local unit, so they keep two places: "₦12.50".
  static String fee(String symbol, int hundredths) => _twoPlaces(symbol, hundredths);

  static String _twoPlaces(String symbol, int hundredths) =>
      '$symbol${_whole.format(hundredths ~/ 100)}.${(hundredths % 100).toString().padLeft(2, '0')}';
}
