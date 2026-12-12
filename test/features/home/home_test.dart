import 'package:bloc_test/bloc_test.dart';
import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/features/home/data/models/dollar_balance_model.dart';
import 'package:fliq/features/home/domain/entities/dollar_balance.dart';
import 'package:fliq/features/home/domain/repositories/balance_repository.dart';
import 'package:fliq/features/home/presentation/cubit/home_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Balances extends Mock implements BalanceRepository {}

void main() {
  test('reads the balance with its naira rate', () {
    final balance = DollarBalanceModel.fromJson({
      'usd': '10.00',
      'on_the_way_usd': '0.00',
      'home': {'currency': 'NGN', 'rate': '1500.50'},
    });

    expect(balance, const DollarBalance(usd: '10.00', onTheWayUsd: '0.00', nairaPerDollar: 1500.50));
    expect(balance.aboutNaira, 15005);
    expect(balance.hasMoneyOnTheWay, isFalse);
  });

  test('has no naira figure without a rate', () {
    final balance = DollarBalanceModel.fromJson({'usd': '10.00', 'on_the_way_usd': '2.00', 'home': null});

    expect(balance.aboutNaira, isNull);
    expect(balance.hasMoneyOnTheWay, isTrue);
  });

  group('HomeCubit', () {
    late _Balances balances;
    const balance = DollarBalance(usd: '3.00', onTheWayUsd: '0.00');

    setUp(() => balances = _Balances());

    blocTest<HomeCubit, HomeState>(
      'loads the balance',
      setUp: () => when(() => balances.balance()).thenAnswer((_) async => const Ok(balance)),
      build: () => HomeCubit(balances),
      act: (cubit) => cubit.refresh(),
      expect: () => [const HomeState(isLoading: true), const HomeState(balance: balance)],
    );

    blocTest<HomeCubit, HomeState>(
      'keeps the last balance when a refresh fails',
      setUp: () => when(() => balances.balance()).thenAnswer((_) async => const Err(OfflineFailure())),
      build: () => HomeCubit(balances),
      seed: () => const HomeState(balance: balance),
      act: (cubit) => cubit.refresh(),
      expect: () => [
        const HomeState(balance: balance, isLoading: true),
        HomeState(balance: balance, error: const OfflineFailure().message),
      ],
    );

    blocTest<HomeCubit, HomeState>(
      'shows what arrived when the balance goes up, then hides it',
      setUp: () =>
          when(() => balances.balance())
              .thenAnswer((_) async => const Ok(DollarBalance(usd: '5.50', onTheWayUsd: '0.00'))),
      build: () => HomeCubit(balances, bannerTime: Duration.zero),
      seed: () => const HomeState(balance: balance),
      act: (cubit) => cubit.refresh(),
      wait: const Duration(milliseconds: 10),
      expect: () => [
        const HomeState(balance: balance, isLoading: true),
        const HomeState(
          balance: DollarBalance(usd: '5.50', onTheWayUsd: '0.00'),
          arrivedUsd: 2.5,
        ),
        const HomeState(
          balance: DollarBalance(usd: '5.50', onTheWayUsd: '0.00'),
        ),
      ],
    );
  });
}
