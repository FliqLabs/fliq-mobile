import 'package:intl/intl.dart';

/// Short dates for passkeys and devices: "3 Dec 2026" and "used 2 days ago".
abstract final class Ago {
  static final _date = DateFormat('d MMM y');

  static String date(DateTime at) => _date.format(at.toLocal());

  static String of(DateTime at, {DateTime? now}) {
    final gap = (now ?? DateTime.now()).difference(at);
    if (gap.inMinutes < 1) return 'now';
    if (gap.inMinutes < 60) return gap.inMinutes == 1 ? '1 minute ago' : '${gap.inMinutes} minutes ago';
    if (gap.inHours < 24) return gap.inHours == 1 ? '1 hour ago' : '${gap.inHours} hours ago';
    if (gap.inDays == 1) return 'yesterday';
    if (gap.inDays < 30) return '${gap.inDays} days ago';
    return 'on ${date(at)}';
  }
}
