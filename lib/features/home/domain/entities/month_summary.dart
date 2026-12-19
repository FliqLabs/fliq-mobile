import 'package:equatable/equatable.dart';

import '../../../activity/domain/entities/activity_item.dart';

final class MonthDay extends Equatable {
  const MonthDay({this.moneyIn = 0, this.moneyOut = 0});

  final double moneyIn;
  final double moneyOut;

  MonthDay add({double moneyIn = 0, double moneyOut = 0}) =>
      MonthDay(moneyIn: this.moneyIn + moneyIn, moneyOut: this.moneyOut + moneyOut);

  @override
  List<Object?> get props => [moneyIn, moneyOut];
}

final class MonthSummary extends Equatable {
  const MonthSummary._({
    required this.moneyIn,
    required this.moneyOut,
    required this.cashedOutNaira,
    required this.cashOuts,
    required this.days,
    required this.daysInMonth,
  });

  static const _finished = {'paid', 'received', 'sent'};

  factory MonthSummary.of(List<ActivityItem> history, {DateTime? now}) {
    final today = now ?? DateTime.now();
    final days = List.filled(today.day, const MonthDay());
    var moneyIn = 0.0;
    var moneyOut = 0.0;
    var cashedOutNaira = 0;
    var cashOuts = 0;
    for (final item in history) {
      final at = item.at.toLocal();
      if (!_finished.contains(item.status) || at.year != today.year || at.month != today.month) continue;
      final usd = double.tryParse(item.usd ?? '') ?? 0;
      final day = (at.day < days.length ? at.day : days.length) - 1;
      switch (item.kind) {
        case ActivityKind.deposit || ActivityKind.transferIn:
          moneyIn += usd;
          days[day] = days[day].add(moneyIn: usd);
        case ActivityKind.transferOut:
          moneyOut += usd;
          days[day] = days[day].add(moneyOut: usd);
        case ActivityKind.payout:
          moneyOut += usd;
          days[day] = days[day].add(moneyOut: usd);
          cashOuts += 1;
          cashedOutNaira += item.nairaAmount ?? 0;
        case ActivityKind.refused || ActivityKind.unknown:
          break;
      }
    }
    return MonthSummary._(
      moneyIn: moneyIn,
      moneyOut: moneyOut,
      cashedOutNaira: cashedOutNaira,
      cashOuts: cashOuts,
      days: days,
      daysInMonth: DateTime(today.year, today.month + 1, 0).day,
    );
  }

  static const floor = 0.14;

  final double moneyIn;
  final double moneyOut;
  final int cashedOutNaira;
  final int cashOuts;
  final List<MonthDay> days;
  final int daysInMonth;

  List<double> get levels {
    var running = 0.0;
    final totals = [for (final day in days) running += day.moneyIn - day.moneyOut];
    final low = totals.fold(0.0, (a, b) => a < b ? a : b);
    final high = totals.fold(0.0, (a, b) => a > b ? a : b);
    if (high <= low) return [for (final _ in totals) floor];
    return [for (final total in totals) floor + (1 - floor) * (total - low) / (high - low)];
  }

  @override
  List<Object?> get props => [moneyIn, moneyOut, cashedOutNaira, cashOuts, days, daysInMonth];
}
