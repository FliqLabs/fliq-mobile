import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/features/devices/data/device_key_memory.dart';
import 'package:fliq/features/devices/domain/entities/device_session.dart';
import 'package:fliq/features/devices/domain/services/device_send_signer.dart';
import 'package:fliq/features/devices/presentation/cubit/devices_cubit.dart';
import 'package:fliq/features/lock/presentation/cubit/app_lock_cubit.dart';
import 'package:fliq/features/recovery/domain/entities/passkey.dart';
import 'package:fliq/features/recovery/domain/repositories/recovery_repository.dart';
import 'package:fliq/features/recovery/presentation/cubit/backup_cubit.dart';
import 'package:fliq/features/settings/presentation/screens/security_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../devices/device_fakes.dart';
import '../lock/lock_fakes.dart';

class _Recovery extends Mock implements RecoveryRepository {}

final _phone = DeviceSession(
  id: 'fam_1',
  device: 'Android',
  current: true,
  createdAt: DateTime(2026, 12, 1),
  lastActiveAt: DateTime(2026, 12, 19, 12),
);
final _laptop = DeviceSession(
  id: 'fam_2',
  device: 'Chrome on Mac',
  current: false,
  createdAt: DateTime(2026, 11, 1),
  lastActiveAt: DateTime(2026, 12, 17, 12),
);
final _synced = Passkey(
  id: 'pk_1',
  transports: const ['internal', 'hybrid'],
  createdAt: DateTime(2026, 12, 3),
  lastUsedAt: DateTime(2026, 12, 17, 12),
);
final _local = Passkey(id: 'pk_2', transports: const ['internal'], createdAt: DateTime(2026, 12, 1));

void main() {
  late MockDevices devices;
  late FakeDeviceSendKey key;
  late MemoryDeviceKeyMemory memory;
  late _Recovery recovery;

  setUp(() {
    devices = MockDevices();
    key = FakeDeviceSendKey();
    memory = MemoryDeviceKeyMemory();
    recovery = _Recovery();
    when(devices.sessions).thenAnswer((_) async => Ok([_phone, _laptop]));
    when(recovery.passkeys).thenAnswer((_) async => Ok([_synced, _local]));
  });

  Future<void> show(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1179, 4000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final cubit = DevicesCubit(
      signer: DeviceSendSigner(key: key, memory: memory, devices: devices, stamper: MockStamper()),
      devices: devices,
    );
    final backup = BackupCubit(recovery);
    final AppLockCubit lock = lockWith();
    await tester.runAsync(() async {
      await cubit.load();
      await backup.load();
      await lock.load();
    });
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: cubit),
          BlocProvider.value(value: backup),
          BlocProvider.value(value: lock),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: SecurityScreen(now: () => DateTime(2026, 12, 19, 12)),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('one screen, in the iPhone order: passkeys, backup, money, app lock, sending, devices', (tester) async {
    await show(tester);

    final labels = ['PASSKEYS', 'BACKUP', 'CAN MOVE YOUR MONEY', 'APP LOCK', 'SENDING', 'DEVICES AND SESSIONS'];
    double top(String label) {
      final found = find.text(label, skipOffstage: false);
      expect(found, findsOneWidget, reason: label);
      return tester.getTopLeft(found).dy;
    }

    final tops = [for (final label in labels) top(label)];
    expect([...tops]..sort(), tops);
  });

  testWidgets('lists each passkey with when it was made and used', (tester) async {
    await show(tester);

    expect(find.text('Google Password Manager passkey'), findsOneWidget);
    expect(find.text('Passkey on this device'), findsOneWidget);
    expect(find.text('Made 3 Dec 2026 · used 2 days ago'), findsOneWidget);
    expect(find.text('Made 1 Dec 2026'), findsOneWidget);
    expect(find.text('Active'), findsNWidgets(2));
  });

  testWidgets('no passkey says so, and a failed read says it could not load', (tester) async {
    when(recovery.passkeys).thenAnswer((_) async => const Ok([]));
    await show(tester);
    expect(find.text('No passkey yet. You signed in with email.'), findsOneWidget);

    when(recovery.passkeys).thenAnswer((_) async => const Err(OfflineFailure()));
    await show(tester);
    expect(find.text("We couldn't load your passkeys. Pull down to try again."), findsOneWidget);
  });

  testWidgets('says who can move the money, and every device signed in', (tester) async {
    await show(tester);

    expect(find.text('This phone'), findsOneWidget);
    expect(find.text('Your passkey approves it once, on your next send'), findsOneWidget);
    expect(find.text('Set up'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Chrome on Mac'), 200);
    expect(find.text('This device · active now'), findsOneWidget);
    expect(find.text('Last active 2 days ago'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);
  });

  testWidgets('an active phone asks for the fingerprint, and can be turned off', (tester) async {
    await memory.remember(FakeDeviceSendKey.publicKey);
    await show(tester);

    expect(find.text('Asks for your fingerprint or screen lock every time'), findsOneWidget);
    await tester.tap(find.text('Turn off'));
    await tester.pumpAndSettle();
    expect(find.text('Turn off sending from this phone?'), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(find.text('Turn off').last);
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();

    expect(key.forgotten, 1);
    expect(find.text('Set up'), findsOneWidget);
  });

  testWidgets('signing out another device asks first, then takes it off the list', (tester) async {
    when(() => devices.signOut('fam_2')).thenAnswer((_) async => const Ok(null));
    await show(tester);

    await tester.scrollUntilVisible(find.text('Sign out'), 200);
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Sign out Chrome on Mac?'), findsOneWidget);

    await tester.tap(find.text('Sign out').last);
    await tester.pumpAndSettle();

    verify(() => devices.signOut('fam_2')).called(1);
    expect(find.text('Chrome on Mac'), findsNothing);
  });
}
