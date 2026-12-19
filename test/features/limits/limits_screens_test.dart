import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/features/limits/domain/entities/limits.dart';
import 'package:fliq/features/limits/domain/repositories/limits_repository.dart';
import 'package:fliq/features/limits/presentation/cubit/daily_limit_cubit.dart';
import 'package:fliq/features/limits/presentation/screens/daily_limit_screen.dart';
import 'package:fliq/features/limits/presentation/widgets/limits_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../lock/lock_fakes.dart';

class _Limits extends Mock implements LimitsRepository {}

const _limit500 = Limits(limitCents: 50000, spentCents: 12000, remainingCents: 38000);

void main() {
  late _Limits limits;

  setUp(() => limits = _Limits());

  Future<DailyLimitCubit> show(WidgetTester tester, Limits current, {Widget? screen}) async {
    when(limits.limits).thenAnswer((_) async => Ok(current));
    final cubit = DailyLimitCubit(limits: limits, biometrics: biometricsThat());
    await cubit.load();
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: MaterialApp(theme: AppTheme.dark, home: screen ?? const DailyLimitScreen()),
      ),
    );
    await tester.pump();
    return cubit;
  }

  testWidgets('no limit explains why to set one', (tester) async {
    await show(tester, const Limits(limitCents: null, spentCents: 0, remainingCents: null));

    expect(find.text('No daily limit'), findsOneWidget);
    expect(find.text('Set a limit'), findsOneWidget);
    expect(find.text('Remove limit'), findsNothing);
  });

  testWidgets('a limit shows what is left for the next 24 hours', (tester) async {
    await show(tester, _limit500);

    expect(find.text('Most that can leave in a day'), findsOneWidget);
    expect(find.text('500.00'), findsOneWidget);
    expect(find.text(r'$380.00 left for the next 24 hours'), findsOneWidget);
    expect(find.text('Change limit'), findsOneWidget);
    expect(find.text('Remove limit'), findsOneWidget);
    expect(find.text('Covers cash-outs, payments to people and sends to other wallets.'), findsOneWidget);
  });

  testWidgets('a waiting raise shows when it lands and can be cancelled', (tester) async {
    final cubit = await show(
      tester,
      Limits(
        limitCents: 50000,
        spentCents: 0,
        remainingCents: 50000,
        pending: PendingLimit(limitCents: 100000, effectiveAt: DateTime(2026, 12, 20, 9)),
      ),
    );
    when(limits.cancelPending).thenAnswer((_) async => const Ok(_limit500));

    expect(find.text(r'Going up to $1,000.00'), findsOneWidget);
    expect(find.text('On 20 Dec 2026, 9:00 AM. Until then your limit stays as it is.'), findsOneWidget);

    await tester.tap(find.text('Cancel this change'));
    await tester.pumpAndSettle();

    expect(cubit.state.limits!.pending, isNull);
    expect(find.text(r'Going up to $1,000.00'), findsNothing);
  });

  testWidgets('a waiting removal says so and cannot be asked for twice', (tester) async {
    await show(
      tester,
      Limits(
        limitCents: 50000,
        spentCents: 0,
        remainingCents: 50000,
        pending: PendingLimit(limitCents: null, effectiveAt: DateTime(2026, 12, 20, 9)),
      ),
    );

    expect(find.text('Your limit is being removed'), findsOneWidget);
    expect(find.text('Remove limit'), findsNothing);
  });

  testWidgets('removing asks to confirm, with the 24 hour wait', (tester) async {
    await show(tester, _limit500);
    when(() => limits.setDailyLimit(null)).thenAnswer(
      (_) async => Ok(
        Limits(
          limitCents: 50000,
          spentCents: 12000,
          remainingCents: 38000,
          pending: PendingLimit(limitCents: null, effectiveAt: DateTime(2026, 12, 20, 9)),
        ),
      ),
    );

    await tester.tap(find.text('Remove limit'));
    await tester.pumpAndSettle();
    expect(find.text('Remove your daily limit?'), findsOneWidget);
    expect(
      find.text('It stays in place for 24 hours, then there is no limit. You can cancel any time before that.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Remove limit').last);
    await tester.pumpAndSettle();

    verify(() => limits.setDailyLimit(null)).called(1);
    expect(find.text('Your limit is being removed'), findsOneWidget);
  });

  testWidgets('the editor warns that a raise waits a day, then saves and closes', (tester) async {
    await show(tester, _limit500);
    when(() => limits.setDailyLimit(100000)).thenAnswer(
      (_) async => Ok(
        Limits(
          limitCents: 50000,
          spentCents: 12000,
          remainingCents: 38000,
          pending: PendingLimit(limitCents: 100000, effectiveAt: DateTime(2026, 12, 20, 9)),
        ),
      ),
    );

    await tester.tap(find.text('Change limit'));
    await tester.pumpAndSettle();
    expect(find.text('The most that can leave your account in a day.'), findsOneWidget);

    for (final key in ['1', '0', '0', '0']) {
      await tester.tap(find.text(key).last);
      await tester.pump();
    }
    expect(find.text(r'Takes effect in 24 hours. Your limit stays $500.00 until then.'), findsOneWidget);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text(r'Going up to $1,000.00'), findsOneWidget);
  });

  testWidgets('a lower limit applies as soon as it is saved', (tester) async {
    await show(tester, _limit500);
    await tester.tap(find.text('Change limit'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('5').last);
    await tester.pump();

    expect(find.text('Applies as soon as you save.'), findsOneWidget);
  });

  testWidgets('Settings shows the limit, or Not set', (tester) async {
    await show(
      tester,
      _limit500,
      screen: Scaffold(body: ListView(children: const [LimitsSettings()])),
    );
    expect(find.text(r'$500'), findsOneWidget);

    await show(
      tester,
      const Limits(limitCents: null, spentCents: 0, remainingCents: null),
      screen: Scaffold(body: ListView(children: const [LimitsSettings()])),
    );
    expect(find.text('Not set'), findsOneWidget);
  });
}
