import 'dart:convert';

import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/network/api_client.dart';
import 'package:fliq/core/network/session_store.dart';
import 'package:fliq/core/network/session_tokens.dart';
import 'package:fliq/core/passkey/approval.dart';
import 'package:fliq/core/passkey/passkey_stamper.dart';
import 'package:fliq/features/devices/data/datasources/devices_remote_data_source.dart';
import 'package:fliq/features/devices/data/device_key_memory.dart';
import 'package:fliq/features/devices/data/repositories/devices_repository_impl.dart';
import 'package:fliq/features/devices/domain/entities/device_key_state.dart';
import 'package:fliq/features/devices/domain/entities/device_session.dart';
import 'package:fliq/features/devices/domain/entities/this_phone.dart';
import 'package:fliq/features/devices/domain/services/device_send_signer.dart';
import 'package:fliq/features/devices/presentation/cubit/devices_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';

import 'device_fakes.dart';

final phone = DeviceSession(
  id: 'fam_1',
  device: 'Android',
  current: true,
  createdAt: DateTime.utc(2026, 12, 1),
  lastActiveAt: DateTime.utc(2026, 12, 19),
);
final laptop = DeviceSession(
  id: 'fam_2',
  device: 'Chrome on Mac',
  current: false,
  createdAt: DateTime.utc(2026, 11, 1),
  lastActiveAt: DateTime.utc(2026, 12, 10),
);

void main() {
  group('reading and writing the API', () {
    final requests = <http.Request>[];
    ApiClient api(Object body, {int status = 200}) => ApiClient(
      http: MockClient((request) async {
        requests.add(request);
        return http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});
      }),
      sessions: MemorySessionStore(
        SessionTokens(accessToken: 'a1', refreshToken: 'r1', expiresAt: DateTime.now().add(const Duration(hours: 1))),
      ),
      baseUrl: 'https://api.test',
    );

    setUp(requests.clear);

    test('starts this phone key with its public key, a name and an Idempotency-Key', () async {
      final repository = DevicesRepositoryImpl(
        DevicesRemoteDataSource(
          api({
            'device_key_id': 'sdk_1',
            'state': 'pending',
            'approval': {
              'body': '{}',
              'rp_id': 'fliq.cash',
              'credential_ids': ['c1'],
            },
          }),
        ),
      );

      final state = (await repository.startDeviceKey('02aa', idempotencyKey: 'k1') as Ok<DeviceKeyState>).value;

      final sent = requests.single;
      expect(sent.method, 'POST');
      expect(sent.url.path, '/money/device-keys');
      expect(sent.headers['Idempotency-Key'], 'k1');
      expect(jsonDecode(sent.body), {'public_key': '02aa', 'name': 'Android phone'});
      expect(
        state,
        const DeviceKeyState(
          id: 'sdk_1',
          state: 'pending',
          approval: Approval(body: '{}', rpId: 'fliq.cash', credentialIds: ['c1']),
        ),
      );
    });

    test("approves it with the passkey's stamp", () async {
      final repository = DevicesRepositoryImpl(
        DevicesRemoteDataSource(api({'device_key_id': 'sdk_1', 'state': 'active', 'approval': null})),
      );

      final state =
          (await repository.approveDeviceKey('sdk_1', 'st', idempotencyKey: 'k2') as Ok<DeviceKeyState>).value;

      expect(requests.single.url.path, '/money/device-keys/sdk_1/approve');
      expect(requests.single.headers['Idempotency-Key'], 'k2');
      expect(jsonDecode(requests.single.body), {'stamp': 'st'});
      expect(state.isActive, isTrue);
    });

    test('lists sessions and signs one out', () async {
      final repository = DevicesRepositoryImpl(
        DevicesRemoteDataSource(
          api({
            'items': [
              {
                'session_id': 'fam_1',
                'device': 'Android',
                'current': true,
                'created_at': '2026-12-01T00:00:00.000Z',
                'last_active_at': '2026-12-19T00:00:00.000Z',
              },
            ],
          }),
        ),
      );

      expect((await repository.sessions() as Ok<List<DeviceSession>>).value, [phone]);
      await repository.signOut('fam_2');

      expect(requests.last.method, 'DELETE');
      expect(requests.last.url.path, '/sessions/fam_2');
    });
  });

  group('DevicesCubit', () {
    late MockDevices devices;
    late FakeDeviceSendKey key;
    late MemoryDeviceKeyMemory memory;
    late MockStamper stamper;

    setUpAll(() => registerFallbackValue(const Approval(body: '', rpId: '', credentialIds: [])));

    setUp(() {
      devices = MockDevices();
      key = FakeDeviceSendKey();
      memory = MemoryDeviceKeyMemory();
      stamper = MockStamper();
      when(devices.sessions).thenAnswer((_) async => Ok([phone, laptop]));
    });

    DevicesCubit cubit() => DevicesCubit(
      signer: DeviceSendSigner(key: key, memory: memory, devices: devices, stamper: stamper, newKey: () => 'k'),
      devices: devices,
    );

    test('loads the sessions and whether this phone can send with its key', () async {
      final screen = cubit();
      await screen.load();

      expect(screen.state.sessions, [phone, laptop]);
      expect(screen.state.thisPhone, ThisPhone.notSetUp);
      expect(screen.state.loaded, isTrue);
    });

    test('a failed read leaves the sessions unknown', () async {
      when(devices.sessions).thenAnswer((_) async => const Err(OfflineFailure()));
      final screen = cubit();
      await screen.load();

      expect(screen.state.sessions, isNull);
      expect(screen.state.loaded, isTrue);
    });

    test('setting up asks the passkey once and turns this phone on', () async {
      when(() => devices.startDeviceKey('02aa', idempotencyKey: any(named: 'idempotencyKey'))).thenAnswer(
        (_) async => const Ok(
          DeviceKeyState(
            id: 'sdk_1',
            state: 'pending',
            approval: Approval(body: 'b', rpId: 'r', credentialIds: []),
          ),
        ),
      );
      when(() => stamper.stamp(any())).thenAnswer((_) async => 'st');
      when(() => devices.approveDeviceKey('sdk_1', 'st', idempotencyKey: any(named: 'idempotencyKey')))
          .thenAnswer((_) async => const Ok(DeviceKeyState(id: 'sdk_1', state: 'active')));
      final screen = cubit();
      await screen.load();

      await screen.setUp();

      expect(screen.state.thisPhone, ThisPhone.active);
      expect(screen.state.message, isNull);
    });

    test('a cancelled passkey changes nothing and says nothing', () async {
      when(() => devices.startDeviceKey('02aa', idempotencyKey: any(named: 'idempotencyKey'))).thenAnswer(
        (_) async => const Ok(
          DeviceKeyState(
            id: 'sdk_1',
            state: 'pending',
            approval: Approval(body: 'b', rpId: 'r', credentialIds: []),
          ),
        ),
      );
      when(() => stamper.stamp(any())).thenThrow(const PasskeyCancelled());
      final screen = cubit();
      await screen.load();

      await screen.setUp();

      expect(screen.state.thisPhone, ThisPhone.notSetUp);
      expect(screen.state.message, isNull);
      expect(screen.state.isWorking, isFalse);
    });

    test('a failed set-up says nothing changed', () async {
      when(() => devices.startDeviceKey('02aa', idempotencyKey: any(named: 'idempotencyKey')))
          .thenAnswer((_) async => const Err(OfflineFailure()));
      final screen = cubit();
      await screen.load();

      await screen.setUp();

      expect(screen.state.message, DevicesCubit.notSetUp);
    });

    test('turning off deletes the key', () async {
      await memory.remember('02aa');
      final screen = cubit();
      await screen.load();
      expect(screen.state.thisPhone, ThisPhone.active);

      await screen.turnOff();

      expect(key.forgotten, 1);
      expect(screen.state.thisPhone, ThisPhone.notSetUp);
    });

    test('signing out another device takes it off the list, and a refusal puts it back', () async {
      when(() => devices.signOut('fam_2')).thenAnswer((_) async => const Ok(null));
      final screen = cubit();
      await screen.load();

      await screen.signOut(laptop);
      expect(screen.state.sessions, [phone]);

      when(devices.sessions).thenAnswer((_) async => Ok([phone, laptop]));
      await screen.load();
      when(() => devices.signOut('fam_2')).thenAnswer((_) async => const Err(OfflineFailure()));
      await screen.signOut(laptop);
      expect(screen.state.sessions, [phone, laptop]);
      expect(screen.state.message, DevicesCubit.notSignedOut);
    });

    test('this device is never signed out from here', () async {
      final screen = cubit();
      await screen.load();

      await screen.signOut(phone);

      verifyNever(() => devices.signOut(any()));
    });
  });
}
