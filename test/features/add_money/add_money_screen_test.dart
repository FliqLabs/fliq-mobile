import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/core/widgets/amount_keypad.dart';
import 'package:fliq/features/add_money/domain/entities/bank_top_up.dart';
import 'package:fliq/features/add_money/domain/repositories/top_up_repository.dart';
import 'package:fliq/features/add_money/presentation/cubit/add_money_cubit.dart';
import 'package:fliq/features/add_money/presentation/screens/add_money_screen.dart';
import 'package:fliq/features/add_money/presentation/widgets/top_up_paying_view.dart';
import 'package:fliq/features/send/domain/entities/saved_bank.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/inter_font.dart';

class _TopUps extends Mock implements TopUpRepository {}

void main() {
  setUpAll(loadInter);

  /// A 6.1 inch phone (the iPhone 16's points) and a narrower Android, both with a status bar and gesture bar.
  const phones = {'6.1 inch': Size(393, 852), 'narrow Android': Size(360, 780)};
  const own = SavedBank(
    recipientId: 'rcp_1',
    accountName: 'ADA OBI',
    bankCode: '058',
    bankName: 'GTBank',
    last4: '1234',
    isOwn: true,
  );
  final topUp = BankTopUp(
    id: 'top_1',
    naira: '10030.14',
    usd: '6.50',
    bankName: 'Paystack-Titan',
    accountNumber: '0123456789',
    accountName: 'PAYCREST FLIQ',
    payBy: DateTime(2026, 12, 24, 12, 30),
  );

  Future<void> pump(WidgetTester tester, AddMoneyCubit cubit, {Size size = const Size(393, 852)}) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    tester.view.padding = const FakeViewPadding(top: 36 * 3, bottom: 24 * 3);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: MaterialApp(theme: AppTheme.dark, home: const AddMoneyScreen()),
      ),
    );
    await tester.pump();
  }

  for (final MapEntry(key: name, value: size) in phones.entries) {
    testWidgets('on a $name screen the naira step reads as the iPhone and keeps the whole keypad on screen', (
      tester,
    ) async {
      final cubit = AddMoneyCubit(_TopUps())..amountChanged('5000');
      addTearDown(cubit.close);
      await pump(tester, cubit, size: size);

      expect(tester.takeException(), isNull);
      expect(find.text('Add naira'), findsOneWidget);
      expect(find.text('From any Nigerian bank, into your balance as dollars.'), findsOneWidget);
      expect(find.text('You send'), findsOneWidget);
      expect(find.text('₦5,000'), findsOneWidget);
      for (final chip in ['₦10k', '₦50k', '₦200k', '₦1m']) {
        expect(find.text(chip), findsOneWidget);
      }
      for (final label in ['You get', 'One top-up', 'Up to ₦5,000,000', 'Identity', 'Verified', 'Refunds to']) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('Add your bank'), findsOneWidget);
      expect(find.text('Add your bank to continue'), findsOneWidget);

      final keypad = tester.getRect(find.byType(AmountKeypad));
      expect(keypad.bottom, lessThanOrEqualTo(size.height - 24), reason: 'the keypad sits above the gesture bar');
    });
  }

  testWidgets('with a bank of your own, refunds name it and the button gets the bank details', (tester) async {
    final cubit = AddMoneyCubit(_TopUps())
      ..ownBankAdded(own)
      ..pickAmount(50000);
    addTearDown(cubit.close);
    await pump(tester, cubit);

    expect(find.text('GTBank •••1234'), findsOneWidget);
    expect(find.text('Get bank details'), findsOneWidget);
  });

  testWidgets('the identity step asks once, with the name on the bank account', (tester) async {
    final topUps = _TopUps();
    when(() => topUps.create(5000, kyc: any(named: 'kyc'))).thenAnswer(
      (_) async => const Err(ServerFailure('Add your details', status: 422, code: 'kyc_required')),
    );
    final cubit = AddMoneyCubit(topUps)
      ..ownBankAdded(own)
      ..amountChanged('5000');
    addTearDown(cubit.close);
    await cubit.start();
    await pump(tester, cubit);

    expect(find.text('Confirm who you are'), findsOneWidget);
    expect(find.text('Needed once to pay in naira. Use the name on your bank account.'), findsOneWidget);
    expect(find.text('First name'), findsWidgets);
    expect(find.text('Continue'), findsOneWidget);
    expect(find.text('Change amount'), findsOneWidget);
  });

  testWidgets('the paying screen shows the exact amount, the fee, the account and where the money is', (tester) async {
    tester.view.physicalSize = const Size(393, 852) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: TopUpPayingView(
            topUp: topUp,
            requested: 10000,
            payerName: 'Ada Obi',
            now: () => DateTime(2026, 12, 24, 12),
            onDone: () {},
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Send exactly'), findsOneWidget);
    expect(find.text('₦10,030.14'), findsOneWidget);
    expect(find.text('₦10,000 + ₦30.14 Paycrest fee'), findsOneWidget);
    expect(find.text(r'You get $6.50'), findsOneWidget);
    expect(find.text('Pay within 30:00'), findsOneWidget);
    expect(find.text('Pay from an account in your name'), findsOneWidget);
    expect(find.text('ADA OBI'), findsOneWidget);
    expect(find.text('0123 456 789'), findsOneWidget);
    expect(find.text('Waiting for your transfer'), findsOneWidget);

    await tester.tap(find.text("I've sent it"));
    await tester.pump();
    expect(find.text('Watching for your transfer of'), findsOneWidget);
    expect(find.text('Back to Home'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('past its time the account is never shown again', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: TopUpPayingView(topUp: topUp, now: () => DateTime(2026, 12, 24, 13), onDone: () {}),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('This account has closed'), findsOneWidget);
    expect(find.text('0123 456 789'), findsNothing);
    expect(find.text('Start again'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  test('amounts read as banks want them', () {
    expect(TopUpPayingView.nairaText(10030.14), '₦10,030.14');
    expect(TopUpPayingView.nairaText(10030), '₦10,030');
    expect(TopUpPayingView.plain('10030.10'), '10030.1');
    expect(TopUpPayingView.plain('10030.00'), '10030');
    expect(TopUpPayingView.grouped('0123456789'), '0123 456 789');
  });

  for (final (state, title) in [
    (TopUpState.delivered, r'$6.50 added'),
    (TopUpState.refunded, 'Your naira was sent back'),
    (TopUpState.expired, 'This account expired'),
  ]) {
    testWidgets('finished: ${state.name}', (tester) async {
      final topUps = _TopUps();
      when(() => topUps.create(10000, kyc: any(named: 'kyc'))).thenAnswer((_) async => Ok(topUp));
      when(() => topUps.status('top_1')).thenAnswer(
        (_) async => Ok(
          BankTopUp(
            id: 'top_1',
            naira: '10030.14',
            usd: '6.50',
            bankName: 'b',
            accountNumber: '0',
            accountName: 'n',
            payBy: DateTime(2026),
            state: state,
          ),
        ),
      );
      final cubit = AddMoneyCubit(topUps, pollEvery: const Duration(days: 1))
        ..ownBankAdded(own)
        ..amountChanged('10000');
      addTearDown(cubit.close);
      await cubit.start();
      await cubit.check();
      await pump(tester, cubit);
      expect(find.text(title), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);
    });
  }
}

