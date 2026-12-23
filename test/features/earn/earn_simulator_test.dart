import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/features/earn/presentation/widgets/earn_simulator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('growth compounds at the yearly rate, month by month', () {
    expect(EarnSimulator.grow(200, 0.0838, 12), closeTo(216.76, 0.001));
    expect(EarnSimulator.grow(100, 0, 24), 100);
    expect(EarnSimulator.path(200, 0.0838, 1), hasLength(4));
    expect(EarnSimulator.path(200, 0.0838, 3), hasLength(3));
    expect(EarnSimulator.path(200, 0.0838, 24), hasLength(12));
    expect(EarnSimulator.path(200, 0.0838, 12).last, closeTo(216.76, 0.001));
  });

  testWidgets('the simulator steps the amount and the period, and projects the balance', (tester) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: EarnSimulator(apy: 0.0838, now: DateTime(2026, 12, 23)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Simulate earnings'), findsOneWidget);
    expect(find.text('Your projected balance'), findsOneWidget);
    expect(find.text(r'$200'), findsOneWidget);
    expect(find.text(r'$216.76'), findsOneWidget);
    expect(find.text(r'+$16.76 by Dec 2027'), findsOneWidget);
    for (final label in ['1m', '3m', '1y', '2y']) {
      expect(find.text(label), findsOneWidget);
    }

    await tester.tap(find.bySemanticsLabel('More'));
    await tester.pumpAndSettle();
    expect(find.text(r'$500'), findsOneWidget);
    expect(find.text(r'$541.90'), findsOneWidget);

    await tester.tap(find.text('1m'));
    await tester.pumpAndSettle();
    final month = EarnSimulator.dollars(EarnSimulator.grow(500, 0.0838, 1) - 500);
    expect(find.text('+$month by Jan 2027'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Less'));
    await tester.tap(find.bySemanticsLabel('Less'));
    await tester.tap(find.bySemanticsLabel('Less'));
    await tester.pumpAndSettle();
    expect(find.text(r'$50'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Less'));
    await tester.pumpAndSettle();
    expect(find.text(r'$50'), findsOneWidget, reason: 'the first amount is the floor');
  });
}
