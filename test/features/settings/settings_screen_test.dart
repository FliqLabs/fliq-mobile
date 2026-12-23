import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/core/theme/appearance.dart';
import 'package:fliq/features/auth/domain/entities/passkey_challenge.dart';
import 'package:fliq/features/auth/domain/entities/user.dart';
import 'package:fliq/features/auth/domain/repositories/auth_repository.dart';
import 'package:fliq/features/auth/presentation/bloc/session_cubit.dart';
import 'package:fliq/features/devices/data/device_key_memory.dart';
import 'package:fliq/features/devices/domain/entities/device_session.dart';
import 'package:fliq/features/devices/domain/services/device_send_signer.dart';
import 'package:fliq/features/devices/presentation/cubit/devices_cubit.dart';
import 'package:fliq/features/invite/domain/entities/referral.dart';
import 'package:fliq/features/invite/domain/repositories/referral_repository.dart';
import 'package:fliq/features/invite/presentation/cubit/invite_cubit.dart';
import 'package:fliq/features/limits/domain/entities/limits.dart';
import 'package:fliq/features/limits/domain/repositories/limits_repository.dart';
import 'package:fliq/features/limits/presentation/cubit/daily_limit_cubit.dart';
import 'package:fliq/features/lock/domain/services/biometrics.dart';
import 'package:fliq/features/recovery/domain/entities/passkey.dart';
import 'package:fliq/features/recovery/domain/repositories/recovery_repository.dart';
import 'package:fliq/features/recovery/presentation/cubit/backup_cubit.dart';
import 'package:fliq/features/send/domain/repositories/recipients_repository.dart';
import 'package:fliq/features/send/domain/services/bank_finder.dart';
import 'package:fliq/features/settings/domain/entities/live_rate.dart';
import 'package:fliq/features/settings/domain/entities/notification_settings.dart';
import 'package:fliq/features/settings/domain/repositories/profile_repository.dart';
import 'package:fliq/features/settings/presentation/cubit/notifications_cubit.dart';
import 'package:fliq/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:fliq/features/settings/presentation/screens/notifications_screen.dart';
import 'package:fliq/features/settings/presentation/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../devices/device_fakes.dart';

class _Recipients extends Mock implements RecipientsRepository {}

class _Recovery extends Mock implements RecoveryRepository {}

class _Limits extends Mock implements LimitsRepository {}

class _Referrals extends Mock implements ReferralRepository {}

class _Profile extends Mock implements ProfileRepository {}

final class _Auth implements AuthRepository {
  _Auth(this.user);

  final User user;

  @override
  Stream<void> get signedOut => const Stream.empty();
  @override
  Future<bool> hasSession() async => true;
  @override
  Future<Result<void>> sendLink(String email) async => const Ok(null);
  @override
  Future<Result<User>> verifyLink(String token) async => Ok(user);
  @override
  Future<Result<User>> signInWithGoogle(String idToken, {required String publicKey}) async => Ok(user);
  @override
  Future<Result<User>> currentUser() async => Ok(user);
  @override
  Future<Result<PasskeyChallenge>> passkeyChallenge(PasskeyPurpose purpose) async =>
      const Ok(PasskeyChallenge(challengeId: 'c', options: {}));
  @override
  Future<Result<User>> finishPasskey(
    PasskeyPurpose purpose,
    String challengeId,
    Map<String, dynamic> credential,
  ) async => Ok(user);
  @override
  Future<void> signOut() async {}
}

const _user = User(id: 'u1', fliqName: 'tobi', displayName: 'Tobi Adeyemi', verified: true);

ReferralOverview _overview({int total = 150}) => ReferralOverview.fromJson({
  'enabled': true,
  'code': 'tobi',
  'link': 'https://fliq.cash/i/tobi',
  'inviter_points': 100,
  'friend_points': 50,
  'total_points': total,
});

void main() {
  late _Recipients recipients;
  late _Recovery recovery;
  late _Limits limits;
  late _Referrals referrals;
  late MockDevices devices;
  late MemoryAppearanceStore appearanceStore;

  setUp(() {
    recipients = _Recipients();
    recovery = _Recovery();
    limits = _Limits();
    referrals = _Referrals();
    devices = MockDevices();
    appearanceStore = MemoryAppearanceStore();
    when(recipients.savedBanks).thenAnswer((_) async => const Ok([]));
    when(recovery.passkeys)
        .thenAnswer((_) async => Ok([Passkey(id: 'pk', transports: const [], createdAt: DateTime(2026))]));
    when(limits.limits)
        .thenAnswer((_) async => const Ok(Limits(limitCents: 50000, spentCents: 0, remainingCents: 50000)));
    when(referrals.overview).thenAnswer((_) async => Ok(_overview()));
    when(devices.sessions).thenAnswer(
      (_) async => Ok([
        DeviceSession(
          id: 's1',
          device: 'Pixel 8',
          current: true,
          createdAt: DateTime(2026),
          lastActiveAt: DateTime(2026),
        ),
        DeviceSession(
          id: 's2',
          device: 'Chrome',
          current: false,
          createdAt: DateTime(2026),
          lastActiveAt: DateTime(2026),
        ),
      ]),
    );
  });

  Future<AppearanceCubit> show(WidgetTester tester, {User user = _user}) async {
    final session = SessionCubit(_Auth(user));
    final settings = SettingsCubit(recipients: recipients, finder: BankFinder(recipients));
    final backup = BackupCubit(recovery);
    final daily = DailyLimitCubit(limits: limits, biometrics: _NoBiometrics());
    final invite = InviteCubit(referrals);
    final sessions = DevicesCubit(
      signer: DeviceSendSigner(
        key: FakeDeviceSendKey(),
        memory: MemoryDeviceKeyMemory(),
        devices: devices,
        stamper: MockStamper(),
      ),
      devices: devices,
    );
    final appearance = AppearanceCubit(appearanceStore);
    await tester.runAsync(() async {
      await session.start();
      await settings.load();
      await backup.load();
      await daily.load();
      await invite.load();
      await sessions.load();
    });
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const SettingsScreen()),
        GoRoute(
          path: '/invite',
          builder: (_, _) => const Scaffold(body: Text('the invite screen')),
        ),
      ],
    );
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: session),
          BlocProvider.value(value: settings),
          BlocProvider.value(value: backup),
          BlocProvider.value(value: daily),
          BlocProvider.value(value: invite),
          BlocProvider.value(value: sessions),
          BlocProvider.value(value: appearance),
        ],
        child: MaterialApp.router(theme: AppTheme.dark, routerConfig: router),
      ),
    );
    await tester.pump();
    return appearance;
  }

  List<String> texts(WidgetTester tester) => [
    for (final element in find.byType(Text, skipOffstage: false).evaluate()) (element.widget as Text).data ?? '',
  ];

  testWidgets('the sections and rows come in the iPhone order, with its copy', (tester) async {
    await show(tester);

    final shown = texts(tester);
    const order = [
      'Tobi Adeyemi',
      '@tobi',
      'Verified',
      'ACCOUNT',
      'Your bank account',
      'Not added',
      'Home currency',
      'NGN',
      'Notifications',
      'PLAN AND FRIENDS',
      'Invite friends',
      '150 points',
      'LIMITS',
      'Your daily limit',
      'SECURITY',
      'Passkeys',
      'Pixel 8',
      'Devices and sessions',
      '2 signed in',
      'How your money is held',
      'OTHERS',
      'Live rates',
      'Appearance',
      'System',
      'Sign out',
    ];
    final positions = [for (final text in order) shown.indexOf(text)];
    expect(positions.where((at) => at < 0), isEmpty, reason: '$order\n$positions');
    expect([...positions]..sort(), positions);
  });

  testWidgets('never shows the account under the hood', (tester) async {
    await show(
      tester,
      user: const User(id: 'u1', fliqName: 'tobi', displayName: 'Tobi Adeyemi'),
    );

    for (final text in texts(tester)) {
      expect(text, isNot(contains('.near')));
      expect(text, isNot(contains('fliqaccount')));
      expect(text, isNot(contains('vault')));
    }
    expect(find.text('Verified'), findsNothing);
  });

  testWidgets('a Kenyan home currency shows KES', (tester) async {
    await show(
      tester,
      user: const User(id: 'u1', fliqName: 'tobi', homeCurrency: 'KES'),
    );

    expect(find.text('KES'), findsOneWidget);
    expect(find.text('Your profile'), findsOneWidget);
  });

  testWidgets('with no points yet, Invite friends says what a friend earns, and opens Invite', (tester) async {
    when(referrals.overview).thenAnswer((_) async => Ok(_overview(total: 0)));
    await show(tester);

    expect(find.text('Earn 100 points a friend'), findsOneWidget);
    await tester.tap(find.text('Invite friends'));
    await tester.pumpAndSettle();
    expect(find.text('the invite screen'), findsOneWidget);
  });

  testWidgets('Appearance is a menu of System, Light and Dark that applies and saves at once', (tester) async {
    final appearance = await show(tester);

    await tester.scrollUntilVisible(find.text('Appearance'), 200);
    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('appearance-light')));
    await tester.pumpAndSettle();

    expect(appearance.state, Appearance.light);
    expect(appearanceStore.value, 'light');
    expect(find.text('Light'), findsOneWidget);
  });

  group('Notifications', () {
    late _Profile profile;

    setUp(() {
      profile = _Profile();
      registerFallbackValue(NotificationSettings.newUser);
      when(profile.notificationSettings).thenAnswer((_) async => const Ok(NotificationSettings.newUser));
      when(() => profile.saveNotificationSettings(any()))
          .thenAnswer((call) async => Ok(call.positionalArguments.first as NotificationSettings));
      when(() => profile.rate(any())).thenAnswer(
        (_) async => const Ok(LiveRate(currency: 'NGN', rate: 1452.3, beforeFees: 1460, provider: 'paycrest')),
      );
    });

    Future<NotificationsCubit> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1179, 4000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
      final cubit = NotificationsCubit(profile);
      await tester.runAsync(cubit.load);
      await tester.pumpWidget(
        BlocProvider.value(
          value: cubit,
          child: MaterialApp(theme: AppTheme.dark, home: const NotificationsScreen()),
        ),
      );
      await tester.pump();
      return cubit;
    }

    testWidgets('lists Money, Agents and Rates, with money and agent notices on for a new user', (tester) async {
      await open(tester);

      expect(find.text('MONEY'), findsOneWidget);
      expect(find.text('AGENTS'), findsOneWidget);
      expect(find.text('RATES'), findsOneWidget);
      for (final notice in Notice.values) {
        expect(find.text(notice.title), findsOneWidget);
      }
      expect(find.text('At 80%'), findsOneWidget);
      expect(find.text('Pick a rate below'), findsOneWidget);
      expect(find.text('Alert me above'), findsNothing);
      expect(find.text('Saved to your fliq account, so they follow you to a new phone.'), findsOneWidget);
    });

    testWidgets('turning on the rate alert suggests the next round ten above today and saves it', (tester) async {
      final cubit = await open(tester);

      await tester.tap(find.byKey(const ValueKey('notice-rateAlert')));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();

      expect(cubit.state.rateAbove, 1460);
      expect(find.text(r'When $1 beats ₦1,460'), findsOneWidget);
      expect(find.text('Alert me above'), findsOneWidget);
      final saved = verify(() => profile.saveNotificationSettings(captureAny())).captured.last as NotificationSettings;
      expect(saved.toJson()['rate_alert'], {'enabled': true, 'currency': 'NGN', 'above': 1460.0});
    });

    testWidgets('turning a notice off saves it off', (tester) async {
      await open(tester);

      await tester.tap(find.byKey(const ValueKey('notice-received')));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();

      final saved = verify(() => profile.saveNotificationSettings(captureAny())).captured.last as NotificationSettings;
      expect(saved.toJson()['received'], isFalse);
    });

    test('a failed read keeps the new-user choices', () async {
      when(profile.notificationSettings).thenAnswer((_) async => const Err(OfflineFailure()));
      final cubit = NotificationsCubit(profile);
      await cubit.load();
      expect(cubit.state, NotificationSettings.newUser);
    });
  });
}

final class _NoBiometrics implements Biometrics {
  @override
  Future<bool> isAvailable() async => false;
  @override
  Future<bool> canAuthenticate() async => false;
  @override
  Future<BiometricKind> kind() async => BiometricKind.fingerprint;
  @override
  Future<bool> authenticate(String reason, {required bool allowDeviceCredential}) async => false;
}
