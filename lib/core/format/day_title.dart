import 'package:intl/intl.dart';

abstract final class DayTitle {
  static final _format = DateFormat('EEE d MMM');

  static DateTime day(DateTime at) {
    final local = at.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  static String of(DateTime at, {DateTime? now}) {
    final date = day(at);
    final today = day(now ?? DateTime.now());
    if (date == today) return 'Today';
    if (date == today.subtract(const Duration(days: 1))) return 'Yesterday';
    return _format.format(date);
  }
}
