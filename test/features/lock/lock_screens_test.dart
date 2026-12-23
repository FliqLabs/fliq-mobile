import 'dart:async';

import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/features/auth/domain/entities/passkey_challenge.dart';
import 'package:fliq/features/auth/domain/entities/user.dart';
import 'package:fliq/features/auth/domain/repositories/auth_repository.dart';
import 'package:fliq/features/auth/presentation/bloc/session_cubit.dart';
import 'package:fliq/features/lock/data/lock_store.dart';
import 'package:fliq/features/lock/domain/entities/lock_delay.dart';
import 'package:fliq/features/lock/presentation/cubit/app_lock_cubit.dart';
import 'package:fliq/features/lock/presentation/screens/lock_screen.dart';
import 'package:fliq/features/lock/presentation/widgets/app_lock_gate.dart';
import 'package:fliq/features/lock/presentation/widgets/app_lock_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'lock_fakes.dart';

class _Auth implements AuthRepository {
  bool signedOutCalled = false;

  @override
  Stream<void> get signedOut => const Stream.empty();
  @override
  Future<bool> hasSession() async => true;
  @override
  Future<Result<User>> currentUser() async => const Ok(_ada);
  @override
  Future<void> signOut() async => signedOutCalled = true;
  @override
  Future<Result<void>> sendLink(String email) => throw UnimplementedError();
  @override
  Future<Result<User>> verifyLink(String token) => throw UnimplementedError();
  @override
  Future<Result<User>> signInWithGoogle(String idToken, {required String publicKey}) => throw UnimplementedError();
  @override
  Future<Result<PasskeyChallenge>> passkeyChallenge(PasskeyPurpose purpose) => throw UnimplementedError();
  @override
  Future<Result<User>> finishPasskey(PasskeyPurpose purpose, String challengeId, Map<String, dynamic> credential) =>
      throw UnimplementedError();
}

const _ada = User(id: 'u1', fliqName: 'ada', displayName: 'Ada');

const _input = ValueKey('passcode-input');

class _Home extends StatelessWidget {
  const _Home({required this.onPay});

  final VoidCallback onPay;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(r'$1,250.00'),
          TextButton(
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              builder: (_) => SizedBox(
                height: 300,
                child: Center(
                  child: TextButton(onPressed: onPay, child: const Text('Pay Tunde')),
                ),
              ),
            ),
            child: const Text('Open sheet'),
          ),
        ],
      ),
    ),
  );
}

void main() {
  late _Auth auth;
  late SessionCubit session;
  late int paid;

  setUp(() {
    auth = _Auth();
    session = SessionCubit(auth)..signedIn(_ada);
    paid = 0;
  });

  Future<void> pumpApp(WidgetTester tester, AppLockCubit lock) async {
    await lock.load();
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: session),
          BlocProvider.value(value: lock),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          builder: (_, child) => AppLockGate(child: child!),
          home: _Home(onPay: () => paid++),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> lifecycle(WidgetTester tester, List<AppLifecycleState> states) async {
    for (final state in states) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
  }

  MemoryLockStore passcodeLock() => MemoryLockStore({'asked': 'true'});

  Future<AppLockCubit> lockedWithPasscode({MockBiometrics? biometrics, Clock? clock}) async {
    final store = passcodeLock();
    final setup = lockWith(store: store);
    await setup.load();
    await setup.setPasscode('123456');
    return lockWith(store: store, biometrics: biometrics ?? biometricsThat(approves: false), clock: clock);
  }

  group('lock screen', () {
    testWidgets('covers the app and an open bottom sheet until the passcode opens it', (tester) async {
      final store = passcodeLock();
      final lock = lockWith(store: store);
      await pumpApp(tester, lock);
      await lock.setPasscode('123456');
      await tester.tap(find.text('Open sheet'));
      await tester.pumpAndSettle();
      expect(find.text('Pay Tunde'), findsOneWidget);

      lock.movedToBackground();
      await lock.setDelay(LockDelay.immediately);
      lock.cameToForeground();
      await tester.pumpAndSettle();

      expect(find.text('fliq is locked'), findsOneWidget);
      await tester.tap(find.text('Pay Tunde'), warnIfMissed: false);
      expect(paid, 0);

      await tester.enterText(find.byKey(_input), '123456');
      await tester.pumpAndSettle();

      expect(find.text('fliq is locked'), findsNothing);
      await tester.tap(find.text('Pay Tunde'));
      expect(paid, 1);
    });

    testWidgets('a wrong passcode says how many tries are left', (tester) async {
      await pumpApp(tester, await lockedWithPasscode());

      await tester.enterText(find.byKey(_input), '000000');
      await tester.pumpAndSettle();

      expect(find.text('Wrong passcode. 4 tries left.'), findsOneWidget);
      expect(find.text('fliq is locked'), findsOneWidget);
    });

    testWidgets('too many tries count down before typing works again', (tester) async {
      final clock = Clock();
      final lock = await lockedWithPasscode(clock: clock);
      await pumpApp(tester, lock);
      for (var i = 0; i < 5; i++) {
        await tester.enterText(find.byKey(_input), '000000');
        await tester.pump();
      }

      expect(find.text('Too many tries. Try again in 30s.'), findsOneWidget);
      expect(tester.widget<TextField>(find.byKey(_input)).enabled, isFalse);

      clock.advance(const Duration(seconds: 12));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Too many tries. Try again in 18s.'), findsOneWidget);

      clock.advance(const Duration(seconds: 18));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Too many tries. Try again in 18s.'), findsNothing);
      expect(tester.widget<TextField>(find.byKey(_input)).enabled, isTrue);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('asks for the fingerprint as soon as it shows, and opens on a match', (tester) async {
      final biometrics = biometricsThat();
      final lock = lockWith(store: MemoryLockStore({'asked': 'true', 'biometrics': 'true'}), biometrics: biometrics);
      await pumpApp(tester, lock);

      verify(() => biometrics.authenticate('Unlock fliq', allowDeviceCredential: true)).called(1);
      expect(find.text('fliq is locked'), findsNothing);
      expect(find.text(r'$1,250.00'), findsOneWidget);
    });

    testWidgets('a cancelled fingerprint leaves a button to try again', (tester) async {
      final biometrics = biometricsThat(approves: false);
      final lock = lockWith(store: MemoryLockStore({'asked': 'true', 'biometrics': 'true'}), biometrics: biometrics);
      await pumpApp(tester, lock);
      expect(find.text('fliq is locked'), findsOneWidget);

      when(() => biometrics.authenticate(any(), allowDeviceCredential: any(named: 'allowDeviceCredential')))
          .thenAnswer((_) async => true);
      await tester.tap(find.text('Unlock with fingerprint'));
      await tester.pumpAndSettle();

      expect(find.text('fliq is locked'), findsNothing);
    });

    testWidgets("Android's back button can't reach the screens under the lock", (tester) async {
      final lock = await lockedWithPasscode();
      await pumpApp(tester, lock);

      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();

      expect(find.text('fliq is locked'), findsOneWidget);
    });

    testWidgets('forgot passcode signs out and clears the lock', (tester) async {
      final lock = await lockedWithPasscode();
      await pumpApp(tester, lock);

      await tester.tap(find.text('Forgot passcode?'));
      await tester.pumpAndSettle();
      expect(find.text('Sign out to reset your passcode?'), findsOneWidget);
      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();

      expect(auth.signedOutCalled, isTrue);
      expect(session.state, isA<SignedOut>());
      expect(lock.state.isEnabled, isFalse);
      expect(find.text('fliq is locked'), findsNothing);
    });

    testWidgets('locks again after a minute away, not before', (tester) async {
      final clock = Clock();
      final lock = lockWith(store: MemoryLockStore({'asked': 'true', 'biometrics': 'true'}), clock: clock);
      await pumpApp(tester, lock);
      expect(find.text('fliq is locked'), findsNothing);

      await lifecycle(tester, [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]);
      clock.advance(const Duration(seconds: 30));
      await lifecycle(tester, [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]);
      expect(lock.state.isLocked, isFalse);

      final biometrics = biometricsThat(approves: false);
      final strict = lockWith(
        store: MemoryLockStore({'asked': 'true', 'biometrics': 'true'}),
        clock: clock,
        biometrics: biometrics,
      );
      await strict.load();
      strict.unlock();
      await pumpApp(tester, strict);
      await lifecycle(tester, [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]);
      clock.advance(const Duration(minutes: 1));
      await lifecycle(tester, [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]);

      expect(find.text('fliq is locked'), findsOneWidget);
    });
  });

  group('privacy cover', () {
    testWidgets('hides balances while fliq is off screen with a lock on', (tester) async {
      final lock = lockWith(store: MemoryLockStore({'asked': 'true'}));
      await pumpApp(tester, lock);
      await lock.setPasscode('123456');

      await lifecycle(tester, [AppLifecycleState.inactive]);
      expect(find.byType(PrivacyCover), findsOneWidget);

      await lifecycle(tester, [AppLifecycleState.resumed]);
      expect(find.byType(PrivacyCover), findsNothing);
    });

    testWidgets('stays away without a lock', (tester) async {
      await pumpApp(tester, lockWith(store: MemoryLockStore({'asked': 'true'})));

      await lifecycle(tester, [AppLifecycleState.inactive]);
      expect(find.byType(PrivacyCover), findsNothing);
      await lifecycle(tester, [AppLifecycleState.resumed]);
    });
  });

  group('secure fliq', () {
    testWidgets('is asked once after onboarding, and "Not now" lets the user in', (tester) async {
      final lock = lockWith();
      await pumpApp(tester, lock);

      expect(find.text('Secure fliq'), findsOneWidget);
      expect(find.text('Use fingerprint'), findsOneWidget);
      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();

      expect(find.text('Secure fliq'), findsNothing);
      expect(lock.state.needsSetup, isFalse);
    });

    testWidgets('"Use fingerprint" turns the lock on', (tester) async {
      final lock = lockWith();
      await pumpApp(tester, lock);

      await tester.tap(find.text('Use fingerprint'));
      await tester.pumpAndSettle();

      expect(find.text('Secure fliq'), findsNothing);
      expect(lock.state.usesBiometrics, isTrue);
    });

    testWidgets('without biometrics, the passcode is the way, typed twice', (tester) async {
      final lock = lockWith(biometrics: biometricsThat(available: false));
      await pumpApp(tester, lock);
      expect(find.text('Use fingerprint'), findsNothing);

      await tester.tap(find.text('Set a passcode'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(_input), '123456');
      await tester.pumpAndSettle();
      expect(find.text('Enter it again'), findsOneWidget);
      await tester.enterText(find.byKey(_input), '654321');
      await tester.pumpAndSettle();
      expect(find.text("Those didn't match. Start again."), findsOneWidget);
      await tester.enterText(find.byKey(_input), '123456');
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(_input), '123456');
      await tester.pumpAndSettle();

      expect(lock.state.hasPasscode, isTrue);
      expect(find.text('Secure fliq'), findsNothing);
    });

    testWidgets('is not asked before a name is claimed', (tester) async {
      session.signedIn(const User(id: 'u1'));
      await pumpApp(tester, lockWith());

      expect(find.text('Secure fliq'), findsNothing);
    });
  });

  group('settings', () {
    Future<void> pumpSettings(WidgetTester tester, AppLockCubit lock) async {
      await lock.load();
      await tester.pumpWidget(
        BlocProvider.value(
          value: lock,
          child: MaterialApp(
            theme: AppTheme.dark,
            home: Scaffold(body: ListView(children: const [AppLockSettings()])),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('the fingerprint switch asks for it before turning on', (tester) async {
      final biometrics = biometricsThat();
      final lock = lockWith(biometrics: biometrics, store: MemoryLockStore({'asked': 'true'}));
      await pumpSettings(tester, lock);
      expect(find.text('Lock with fingerprint'), findsOneWidget);
      expect(find.text('Fingerprint to send'), findsOneWidget);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      verify(() => biometrics.authenticate('Unlock fliq', allowDeviceCredential: false)).called(1);
      expect(lock.state.usesBiometrics, isTrue);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(lock.state.usesBiometrics, isFalse);
    });

    testWidgets('the switch is off limits on a phone without biometrics', (tester) async {
      await pumpSettings(tester, lockWith(biometrics: biometricsThat(available: false)));

      expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);
      expect(find.textContaining('Add a fingerprint or face'), findsOneWidget);
    });

    testWidgets('set, change and remove the passcode', (tester) async {
      final lock = lockWith(store: MemoryLockStore({'asked': 'true'}));
      await pumpSettings(tester, lock);

      await tester.tap(find.text('Set'));
      await tester.pumpAndSettle();
      expect(find.text('Choose a passcode'), findsOneWidget);
      await tester.enterText(find.byKey(_input), '123456');
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(_input), '123456');
      await tester.pumpAndSettle();

      expect(lock.state.hasPasscode, isTrue);
      expect(find.text('Change'), findsOneWidget);
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      expect(lock.state.hasPasscode, isFalse);
      expect(find.text('Set'), findsOneWidget);
    });

    testWidgets('the lock delay is picked from the iPhone choices', (tester) async {
      final lock = lockWith(store: MemoryLockStore({'asked': 'true', 'biometrics': 'true'}));
      await pumpSettings(tester, lock);
      expect(find.text('After 1 minute'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('lock-delay')));
      await tester.pumpAndSettle();
      expect(find.text('Immediately'), findsOneWidget);
      await tester.tap(find.text('After 5 minutes'));
      await tester.pumpAndSettle();

      expect(lock.state.delay, LockDelay.fiveMinutes);
      expect(find.text('After 5 minutes'), findsOneWidget);
    });
  });

  tearDown(() => unawaited(session.close()));
}
