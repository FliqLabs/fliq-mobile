import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/passkey/passkey_ceremony.dart';
import 'package:fliq/core/passkey/passkey_memory.dart';
import 'package:fliq/core/passkey/passkey_stamper.dart';
import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/features/auth/domain/entities/passkey_challenge.dart';
import 'package:fliq/features/auth/domain/entities/user.dart';
import 'package:fliq/features/auth/domain/repositories/auth_repository.dart';
import 'package:fliq/features/auth/presentation/bloc/session_cubit.dart';
import 'package:fliq/features/home/domain/repositories/dollar_account_repository.dart';
import 'package:fliq/features/home/presentation/cubit/dollar_account_cubit.dart';
import 'package:fliq/features/home/presentation/screens/dollar_account_gate_screen.dart';
import 'package:fliq/features/home/presentation/widgets/dollar_account_gate.dart';
import 'package:fliq/features/receive/domain/entities/money_wallet.dart';
import 'package:fliq/features/receive/domain/repositories/wallet_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Wallets extends Mock implements WalletRepository {}

class _Accounts extends Mock implements DollarAccountRepository {}

class _Passkeys extends Mock implements PasskeyCeremony {}

class _Auth extends Mock implements AuthRepository {}

const _wallet = MoneyWallet(address: 'So1ana', balance: '0', canReceive: true);
const _noWallet = ServerFailure('No dollar wallet', status: 404);
const _challenge = PasskeyChallenge(challengeId: 'ch_1', options: {'challenge': 'abc'});
const _made = PasskeyResult(credential: {'id': 'cred'}, credentialId: 'cred');

void main() {
  late _Wallets wallets;
  late _Accounts accounts;
  late _Passkeys passkeys;
  late MemoryPasskeyMemory memory;

  setUpAll(() {
    registerFallbackValue(<String, dynamic>{});
  });

  setUp(() {
    wallets = _Wallets();
    accounts = _Accounts();
    passkeys = _Passkeys();
    memory = MemoryPasskeyMemory();
  });

  DollarAccountCubit build() => DollarAccountCubit(
    wallets: wallets,
    accounts: accounts,
    passkeys: passkeys,
    memory: memory,
    settle: Duration.zero,
  );

  group('which account', () {
    blocTest<DollarAccountCubit, DollarAccountState>(
      'the server says there is a dollar wallet: ready',
      setUp: () => when(wallets.wallet).thenAnswer((_) async => const Ok(_wallet)),
      build: build,
      act: (cubit) => cubit.check(),
      expect: () => [const DollarAccountState(account: DollarAccount.ready)],
    );

    blocTest<DollarAccountCubit, DollarAccountState>(
      'the server answers 404 on the dollar wallet: the gate is needed',
      setUp: () => when(wallets.wallet).thenAnswer((_) async => const Err(_noWallet)),
      build: build,
      act: (cubit) => cubit.check(),
      expect: () => [const DollarAccountState(account: DollarAccount.needed)],
    );

    blocTest<DollarAccountCubit, DollarAccountState>(
      'offline: nobody is locked out of their own app',
      setUp: () => when(wallets.wallet).thenAnswer((_) async => const Err(OfflineFailure())),
      build: build,
      act: (cubit) => cubit.check(),
      expect: () => const <DollarAccountState>[],
    );

    blocTest<DollarAccountCubit, DollarAccountState>(
      'signing out forgets the answer',
      build: build,
      seed: () => const DollarAccountState(account: DollarAccount.needed),
      act: (cubit) => cubit.reset(),
      expect: () => [const DollarAccountState()],
    );
  });

  group('setting up', () {
    blocTest<DollarAccountCubit, DollarAccountState>(
      'the passkey, the wallet, the switch over, then the gate closes',
      setUp: () {
        when(accounts.options).thenAnswer((_) async => const Ok(_challenge));
        when(() => passkeys.register(any())).thenAnswer((_) async => _made);
        when(() => accounts.create('ch_1', any())).thenAnswer((_) async => const Ok(_wallet));
        when(wallets.wallet).thenAnswer((_) async => const Ok(_wallet));
      },
      build: build,
      seed: () => const DollarAccountState(account: DollarAccount.needed),
      act: (cubit) => cubit.setUp(),
      expect: () => [
        const DollarAccountState(account: DollarAccount.needed, step: DollarAccountStep.approve),
        const DollarAccountState(account: DollarAccount.needed, step: DollarAccountStep.wallet),
        const DollarAccountState(account: DollarAccount.needed, step: DollarAccountStep.switchOver),
        const DollarAccountState(account: DollarAccount.needed, step: DollarAccountStep.switchOver, isDone: true),
        const DollarAccountState(account: DollarAccount.ready, step: DollarAccountStep.switchOver, isDone: true),
      ],
      verify: (_) async {
        verify(() => accounts.create('ch_1', _made.credential)).called(1);
        expect(await memory.ids(), ['cred']);
      },
    );

    blocTest<DollarAccountCubit, DollarAccountState>(
      'the passkey sheet closed: back to the start, with nothing to say',
      setUp: () {
        when(accounts.options).thenAnswer((_) async => const Ok(_challenge));
        when(() => passkeys.register(any())).thenThrow(const PasskeyCancelled());
      },
      build: build,
      seed: () => const DollarAccountState(account: DollarAccount.needed),
      act: (cubit) => cubit.setUp(),
      expect: () => [
        const DollarAccountState(account: DollarAccount.needed, step: DollarAccountStep.approve),
        const DollarAccountState(account: DollarAccount.needed),
      ],
    );

    blocTest<DollarAccountCubit, DollarAccountState>(
      'made already from another phone (409): just switch over',
      setUp: () {
        when(accounts.options).thenAnswer((_) async => const Ok(_challenge));
        when(() => passkeys.register(any())).thenAnswer((_) async => _made);
        when(() => accounts.create(any(), any()))
            .thenAnswer((_) async => const Err(ServerFailure('This account already has a wallet', status: 409)));
        when(wallets.wallet).thenAnswer((_) async => const Ok(_wallet));
      },
      build: build,
      seed: () => const DollarAccountState(account: DollarAccount.needed),
      act: (cubit) => cubit.setUp(),
      expect: () => [
        const DollarAccountState(account: DollarAccount.needed, step: DollarAccountStep.approve),
        const DollarAccountState(account: DollarAccount.needed, step: DollarAccountStep.wallet),
        const DollarAccountState(account: DollarAccount.needed, step: DollarAccountStep.switchOver),
        const DollarAccountState(account: DollarAccount.needed, step: DollarAccountStep.switchOver, isDone: true),
        const DollarAccountState(account: DollarAccount.ready, step: DollarAccountStep.switchOver, isDone: true),
      ],
    );

    blocTest<DollarAccountCubit, DollarAccountState>(
      'the server refuses: the words it gave, and a Try again',
      setUp: () {
        when(accounts.options).thenAnswer((_) async => const Ok(_challenge));
        when(() => passkeys.register(any())).thenAnswer((_) async => _made);
        when(() => accounts.create(any(), any()))
            .thenAnswer((_) async => const Err(ServerFailure('Verify your identity first', status: 400)));
      },
      build: build,
      seed: () => const DollarAccountState(account: DollarAccount.needed),
      act: (cubit) => cubit.setUp(),
      expect: () => [
        const DollarAccountState(account: DollarAccount.needed, step: DollarAccountStep.approve),
        const DollarAccountState(account: DollarAccount.needed, step: DollarAccountStep.wallet),
        const DollarAccountState(account: DollarAccount.needed, problem: 'Verify your identity first'),
      ],
    );
  });

  group('the gate', () {
    const user = User(id: 'u1', fliqName: 'ada.fliq.near', displayName: 'Ada');

    /// The layers that keep touches and screen readers off Home while the gate is up.
    final gateShield = find.descendant(of: find.byType(DollarAccountGate), matching: find.byType(IgnorePointer)).first;
    final gateBlind = find
        .descendant(of: find.byType(DollarAccountGate), matching: find.byType(ExcludeSemantics))
        .first;

    Future<(SessionCubit, DollarAccountCubit)> show(WidgetTester tester, {required SessionState session}) async {
      // Only the session's own state matters here: the server is never asked to sign in or out.
      // Test fonts draw every glyph a full square, so the words are far wider than Inter's: a big phone keeps the
      // card's rows and button whole.
      tester.view.physicalSize = const Size(480 * 3, 1040 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final auth = _Auth();
      when(() => auth.signedOut).thenAnswer((_) => const Stream.empty());
      when(auth.signOut).thenAnswer((_) async {});
      final sessions = SessionCubit(auth);
      if (session is SignedIn && session.user != null) sessions.signedIn(session.user!);
      final cubit = build();
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider.value(value: sessions),
            BlocProvider.value(value: cubit),
          ],
          child: MaterialApp(
            theme: AppTheme.dark,
            home: const DollarAccountGate(
              child: Scaffold(body: Center(child: Text('Home'))),
            ),
          ),
        ),
      );
      return (sessions, cubit);
    }

    testWidgets('an account on the vault sets up its dollar account before Home', (tester) async {
      when(wallets.wallet).thenAnswer((_) async => const Err(_noWallet));
      await show(tester, session: const SignedIn(user));
      await tester.pumpAndSettle();

      expect(find.text(DollarAccountGateScreen.eyebrow), findsOneWidget);
      expect(find.text(DollarAccountGateScreen.title), findsOneWidget);
      expect(find.text(DollarAccountGateScreen.body), findsOneWidget);
      expect(find.text('Your dollar wallet'), findsOneWidget);
      for (final step in DollarAccountStep.values) {
        expect(find.text(step.title), findsOneWidget);
      }
      expect(find.text('Continue with passkey'), findsOneWidget);
      // Home is under the gate and cannot be reached.
      expect(tester.widget<IgnorePointer>(gateShield).ignoring, isTrue);
      expect(tester.widget<ExcludeSemantics>(gateBlind).excluding, isTrue);
      // The back button does not close it.
      expect(tester.widget<PopScope>(find.byType(PopScope)).canPop, isFalse);
    });

    testWidgets('while the first wallet check is in flight, Home shows and the gate never flashes', (tester) async {
      // A Google account's dollar account is made at sign-in, so the answer is 200; the gate must not show before it.
      final answer = Completer<Result<MoneyWallet>>();
      when(wallets.wallet).thenAnswer((_) => answer.future);
      final (_, cubit) = await show(tester, session: const SignedIn(user));
      await tester.pump();

      expect(cubit.state.account, DollarAccount.unknown);
      expect(cubit.state.needsSetUp, isFalse);
      expect(find.text(DollarAccountGateScreen.title), findsNothing);
      expect(find.text('Home'), findsOneWidget);
      expect(tester.widget<IgnorePointer>(gateShield).ignoring, isFalse);

      answer.complete(const Ok(_wallet));
      await tester.pumpAndSettle();
      expect(find.text(DollarAccountGateScreen.title), findsNothing);
    });

    testWidgets('an account with its dollar wallet goes straight to Home', (tester) async {
      when(wallets.wallet).thenAnswer((_) async => const Ok(_wallet));
      await show(tester, session: const SignedIn(user));
      await tester.pumpAndSettle();

      expect(find.text(DollarAccountGateScreen.title), findsNothing);
      expect(find.text('Home'), findsOneWidget);
      expect(tester.widget<IgnorePointer>(gateShield).ignoring, isFalse);
    });

    testWidgets('the step is completed and the gate lands on Home', (tester) async {
      when(wallets.wallet).thenAnswer((_) async => const Err(_noWallet));
      when(accounts.options).thenAnswer((_) async => const Ok(_challenge));
      when(() => passkeys.register(any())).thenAnswer((_) async => _made);
      when(() => accounts.create(any(), any())).thenAnswer((_) async {
        when(wallets.wallet).thenAnswer((_) async => const Ok(_wallet));
        return const Ok(_wallet);
      });
      await show(tester, session: const SignedIn(user));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Continue with passkey'));
      await tester.tap(find.text('Continue with passkey'));
      await tester.pumpAndSettle();

      expect(find.text(DollarAccountGateScreen.title), findsNothing);
      expect(find.text('Home'), findsOneWidget);
    });

    testWidgets('signing out forgets the answer, so the gate is down for the next account', (tester) async {
      when(wallets.wallet).thenAnswer((_) async => const Err(_noWallet));
      final (sessions, cubit) = await show(tester, session: const SignedIn(user));
      await tester.pumpAndSettle();
      expect(cubit.state.needsSetUp, isTrue);

      await sessions.signOut();
      await tester.pumpAndSettle();

      expect(cubit.state, const DollarAccountState());
      expect(find.text(DollarAccountGateScreen.title), findsNothing);
    });
  });
}
