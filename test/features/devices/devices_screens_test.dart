import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/theme/app_theme.dart';
import 'package:fliq/features/devices/data/device_key_memory.dart';
import 'package:fliq/features/devices/domain/entities/device_session.dart';
import 'package:fliq/features/devices/domain/services/device_send_signer.dart';
import 'package:fliq/features/devices/presentation/cubit/devices_cubit.dart';
import 'package:fliq/features/devices/presentation/screens/devices_screen.dart';
import 'package:fliq/features/devices/presentation/widgets/devices_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'device_fakes.dart';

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

void main() {
  late MockDevices devices;
  late FakeDeviceSendKey key;
  late MemoryDeviceKeyMemory memory;

  setUp(() {
    devices = MockDevices();
    key = FakeDeviceSendKey();
    memory = MemoryDeviceKeyMemory();
    when(devices.sessions).thenAnswer((_) async => Ok([_phone, _laptop]));
  });

  Future<DevicesCubit> show(WidgetTester tester, {Widget? screen}) async {
    final cubit = DevicesCubit(
      signer: DeviceSendSigner(key: key, memory: memory, devices: devices, stamper: MockStamper()),
      devices: devices,
    );
    await cubit.load();
    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: MaterialApp(
          theme: AppTheme.dark,
          home: screen ?? DevicesScreen(now: () => DateTime(2026, 12, 19, 12)),
        ),
      ),
    );
    await tester.pump();
    return cubit;
  }

  testWidgets('lists who can move the money and every device signed in', (tester) async {
    await show(tester);

    expect(find.text('Your passkey'), findsOneWidget);
    expect(find.text('This phone'), findsOneWidget);
    expect(find.text('Your passkey approves it once, on your next send'), findsOneWidget);
    expect(find.text('Set up'), findsOneWidget);
    expect(find.text('This device · active now'), findsOneWidget);
    expect(find.text('Chrome on Mac'), findsOneWidget);
    expect(find.text('Last active 2 days ago'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);
  });

  testWidgets('an active phone says it asks for the fingerprint, and can be turned off', (tester) async {
    await memory.remember(FakeDeviceSendKey.publicKey);
    await show(tester);

    expect(find.text('Asks for your fingerprint or screen lock every time'), findsOneWidget);
    await tester.tap(find.text('Turn off'));
    await tester.pumpAndSettle();
    expect(find.text('Turn off sending from this phone?'), findsOneWidget);

    await tester.tap(find.text('Turn off').last);
    await tester.pumpAndSettle();

    expect(key.forgotten, 1);
    expect(find.text('Set up'), findsOneWidget);
  });

  testWidgets('a phone that cannot hold a key keeps the passkey, with nothing to set up', (tester) async {
    key.available = false;
    await show(tester);

    expect(find.text('Sends from this phone use your passkey'), findsOneWidget);
    expect(find.text('Set up'), findsNothing);
  });

  testWidgets('signing out another device asks first, then takes it off the list', (tester) async {
    when(() => devices.signOut('fam_2')).thenAnswer((_) async => const Ok(null));
    await show(tester);

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Sign out Chrome on Mac?'), findsOneWidget);

    await tester.tap(find.text('Sign out').last);
    await tester.pumpAndSettle();

    verify(() => devices.signOut('fam_2')).called(1);
    expect(find.text('Chrome on Mac'), findsNothing);
  });

  testWidgets('Settings shows how many are signed in and opens the list', (tester) async {
    await show(
      tester,
      screen: Scaffold(body: ListView(children: const [DevicesRow()])),
    );

    expect(find.text('2 signed in'), findsOneWidget);
    await tester.tap(find.text('Devices and sessions'));
    await tester.pumpAndSettle();
    expect(find.text('Chrome on Mac'), findsOneWidget);
  });
}
