import 'package:bloc_test/bloc_test.dart';
import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/format/money.dart';
import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/features/home/domain/entities/dollar_balance.dart';
import 'package:fliq/features/home/domain/entities/home_rate.dart';
import 'package:fliq/features/home/domain/repositories/balance_repository.dart';
import 'package:fliq/features/home/domain/repositories/rates_repository.dart';
import 'package:fliq/features/home/presentation/cubit/home_cubit.dart';
import 'package:fliq/features/home/presentation/widgets/balance_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Balances extends Mock implements BalanceRepository {}

class _Rates extends Mock implements RatesRepository {}

const _ngn = HomeRate(currency: 'ngn', perDollar: 1500.5);
const _kes = HomeRate(currency: 'kes', perDollar: 129.2);
const _ghs = HomeRate(currency: 'ghs', perDollar: 15.75);
const _balance = DollarBalance(usd: '10.00', onTheWayUsd: '0.00', nairaPerDollar: 1500.5);

void main() {
  test('a rate reads as on the iPhone: the symbol and two decimals', () {
    expect(Money.rate(1500.5, '₦'), '₦1,500.50');
    expect(Money.rate(129.2, 'KSh'), 'KSh129.20');
    expect(Money.rate(15.75, 'GH₵'), 'GH₵15.75');
    expect(_kes.symbol, 'KSh');
    expect(_ghs.symbol, 'GH₵');
    expect(HomeRate.pillCurrencies, ['ngn', 'kes', 'ghs']);
  });

  group('HomeCubit rates', () {
    late _Balances balances;
    late _Rates rates;

    setUp(() {
      balances = _Balances();
      rates = _Rates();
      when(balances.balance).thenAnswer((_) async => const Ok(_balance));
    });

    blocTest<HomeCubit, HomeState>(
      'reads every corridor at once, naira first; one that fails is left out',
      setUp: () {
        when(() => rates.rate('ngn')).thenAnswer((_) async => const Ok(_ngn));
        when(() => rates.rate('kes')).thenAnswer((_) async => const Ok(_kes));
        when(() => rates.rate('ghs')).thenAnswer((_) async => const Err(OfflineFailure()));
      },
      build: () => HomeCubit(balances, rates: rates),
      act: (cubit) => cubit.loadRates(),
      expect: () => [
        const HomeState(rates: [_ngn, _kes]),
      ],
    );

    blocTest<HomeCubit, HomeState>(
      'a corridor that fails later keeps its last rate',
      setUp: () {
        when(() => rates.rate('ngn')).thenAnswer((_) async => const Err(OfflineFailure()));
        when(() => rates.rate('kes')).thenAnswer((_) async => const Ok(_kes));
        when(() => rates.rate('ghs')).thenAnswer((_) async => const Err(OfflineFailure()));
      },
      build: () => HomeCubit(balances, rates: rates),
      seed: () => const HomeState(rates: [_ngn, _ghs]),
      act: (cubit) => cubit.loadRates(),
      expect: () => [
        const HomeState(rates: [_ngn, _kes, _ghs]),
      ],
    );

    test('until the rates endpoint answers, the balance\'s own naira rate stands in', () {
      expect(const HomeState(balance: _balance).pillRates, [_ngn]);
      expect(const HomeState(balance: _balance, rates: [_kes]).pillRates, [_kes]);
      expect(const HomeState().pillRates, isEmpty);
    });
  });

  group('the rate pill', () {
    Future<void> show(WidgetTester tester, HomeState state) => tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: BalanceView(state: state, onToggleHidden: () {}),
        ),
      ),
    );

    testWidgets('walks naira, shilling and cedi in turn every three seconds while dollars are shown', (tester) async {
      await show(tester, const HomeState(balance: _balance, rates: [_ngn, _kes, _ghs]));
      await tester.pump();

      expect(find.textContaining('₦1,500.50'), findsOneWidget);
      expect(find.textContaining(r'$1 = '), findsOneWidget);

      await tester.pump(BalanceView.walk);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.textContaining('KSh129.20'), findsOneWidget);
      expect(find.textContaining('₦1,500.50'), findsNothing);

      await tester.pump(BalanceView.walk);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.textContaining('GH₵15.75'), findsOneWidget);

      await tester.pump(BalanceView.walk);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.textContaining('₦1,500.50'), findsOneWidget);
    });

    testWidgets('with naira alone it stays put', (tester) async {
      await show(tester, const HomeState(balance: _balance));
      await tester.pump();
      expect(find.textContaining('₦1,500.50'), findsOneWidget);

      await tester.pump(BalanceView.walk * 2);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.textContaining('₦1,500.50'), findsOneWidget);
    });

    testWidgets('no rate yet: a quiet placeholder capsule, never a made-up figure', (tester) async {
      await show(
        tester,
        const HomeState(
          balance: DollarBalance(usd: '10.00', onTheWayUsd: '0.00'),
        ),
      );
      await tester.pump();
      expect(find.textContaining(r'$1 = '), findsNothing);
    });
  });
}
