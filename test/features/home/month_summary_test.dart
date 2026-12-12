import 'package:fliq/features/activity/data/models/activity_model.dart';
import 'package:fliq/features/activity/domain/entities/activity_item.dart';
import 'package:fliq/features/home/domain/entities/month_summary.dart';
import 'package:flutter_test/flutter_test.dart';

ActivityItem _item(ActivityKind kind, String usd, int day, {String status = 'sent', int? naira, int month = 12}) =>
    ActivityItem(
      id: '$kind$day$usd',
      kind: kind,
      status: status,
      at: DateTime(2026, month, day, 12),
      partyName: 'Tunde Bello',
      usd: usd,
      nairaAmount: naira,
    );

void main() {
  final now = DateTime(2026, 12, 12, 18);

  test('adds up this month only, counting cash-outs in naira', () {
    final summary = MonthSummary.of([
      _item(ActivityKind.deposit, '20.00', 2, status: 'received'),
      _item(ActivityKind.transferIn, '5.00', 3, status: 'received'),
      _item(ActivityKind.transferOut, '4.00', 5),
      _item(ActivityKind.payout, '10.00', 10, status: 'paid', naira: 15200),
      _item(ActivityKind.payout, '9.00', 11, status: 'failed', naira: 13000),
      _item(ActivityKind.deposit, '99.00', 20, status: 'received', month: 11),
    ], now: now);

    expect(summary.moneyIn, 25);
    expect(summary.moneyOut, 14);
    expect(summary.cashOuts, 1);
    expect(summary.cashedOutNaira, 15200);
    expect(summary.days.length, 12);
    expect(summary.daysInMonth, 31);
  });

  test('bars trace the running total from floor to full height', () {
    final summary = MonthSummary.of([
      _item(ActivityKind.deposit, '10.00', 1, status: 'received'),
      _item(ActivityKind.transferOut, '10.00', 2),
    ], now: DateTime(2026, 12, 2));

    expect(summary.levels, [1.0, MonthSummary.floor]);
  });

  test('an empty month stays flat', () {
    expect(MonthSummary.of(const [], now: now).levels.toSet(), {MonthSummary.floor});
  });

  test('reads the naira amount of a cash-out', () {
    final item = ActivityModel.item({
      'activity_id': 'act_1',
      'kind': 'payout',
      'status': 'paid',
      'at': '2026-12-10T10:00:00Z',
      'party': {'name': 'Tunde Bello'},
      'usd': '10.00',
      'local': {'amount': '15200', 'currency': 'NGN'},
    });

    expect(item.nairaAmount, 15200);
  });
}
