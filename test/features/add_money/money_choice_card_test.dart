import 'package:fliq/core/router/routes.dart';
import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/features/add_money/presentation/widgets/add_money_choice.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/inter_font.dart';

void main() {
  setUpAll(loadInter);

  Future<MoneyPick?> open(WidgetTester tester, MoneyChoice choice, {bool hasName = true}) async {
    MoneyPick? picked;
    tester.view.physicalSize = const Size(393, 852) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async {
                  picked = await showModalBottomSheet<MoneyPick>(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => MoneyChoiceCard(choice: choice, hasName: hasName),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return picked;
  }

  testWidgets('Add money offers the three ways the iPhone does, in its words', (tester) async {
    await open(tester, MoneyChoice.add);

    expect(find.text('Add money'), findsOneWidget);
    expect(find.text('It lands in your balance as dollars.'), findsOneWidget);
    expect(find.text('Bank transfer'), findsOneWidget);
    expect(find.text('Pay in naira from any Nigerian bank'), findsOneWidget);
    expect(find.text('External wallet'), findsOneWidget);
    expect(find.text('From any wallet or exchange'), findsOneWidget);
    expect(find.text('Your fliq name'), findsOneWidget);
    expect(find.text('Anyone on fliq can pay you'), findsOneWidget);
    expect(find.text('From another app'), findsNothing);
  });

  testWidgets('each Add money way opens its own screen', (tester) async {
    for (final (row, route) in [
      ('Bank transfer', Routes.addMoney),
      ('External wallet', Routes.receive),
      ('Your fliq name', Routes.fliqName),
    ]) {
      MoneyPick? picked;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async => picked = await showModalBottomSheet<MoneyPick>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => const MoneyChoiceCard(choice: MoneyChoice.add, hasName: true),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(row));
      await tester.pumpAndSettle();
      expect(picked?.route, route, reason: row);
    }
  });

  testWidgets('without a fliq name there is nothing to share', (tester) async {
    await open(tester, MoneyChoice.add, hasName: false);
    expect(find.text('Your fliq name'), findsNothing);
    expect(find.text('Bank transfer'), findsOneWidget);
  });

  testWidgets('Send money offers bank, fliq user and wallet', (tester) async {
    await open(tester, MoneyChoice.send);

    expect(find.text('Send money'), findsOneWidget);
    expect(find.text('How do you want to send it?'), findsOneWidget);
    expect(find.text('To a bank account'), findsOneWidget);
    expect(find.text('Bank or mobile money, new or saved'), findsOneWidget);
    expect(find.text('To a fliq user'), findsOneWidget);
    expect(find.text('Instant, no fee'), findsOneWidget);
    expect(find.text('To a wallet'), findsOneWidget);
    expect(find.text('Any stablecoin wallet or exchange'), findsOneWidget);
  });
}
