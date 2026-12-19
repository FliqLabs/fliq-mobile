import 'dart:convert';

import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/passkey/approval.dart';
import 'package:fliq/core/passkey/passkey_stamper.dart';
import 'package:fliq/core/passkey/send_proof.dart';
import 'package:fliq/features/devices/data/device_key_memory.dart';
import 'package:fliq/features/devices/domain/entities/device_key_state.dart';
import 'package:fliq/features/devices/domain/entities/device_stamp.dart';
import 'package:fliq/features/devices/domain/entities/this_phone.dart';
import 'package:fliq/features/devices/domain/services/device_send_key.dart';
import 'package:fliq/features/devices/domain/services/device_send_signer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'device_fakes.dart';

const signOnly = Approval(
  body: '{"type":"ACTIVITY_TYPE_SIGN_TRANSACTION_V2","parameters":{}}',
  rpId: 'fliq.cash',
  credentialIds: ['cred'],
);
const otherActivity = Approval(body: '{"type":"ACTIVITY_TYPE_OTHER"}', rpId: 'fliq.cash', credentialIds: ['cred']);
const keyApproval = Approval(body: '{"type":"ACTIVITY_TYPE_CREATE_API_KEYS"}', rpId: 'fliq.cash', credentialIds: ['c']);

void main() {
  late FakeDeviceSendKey key;
  late MemoryDeviceKeyMemory memory;
  late MockDevices devices;
  late MockStamper stamper;
  late List<SendProof> submitted;
  var keys = 0;

  setUpAll(() => registerFallbackValue(signOnly));

  setUp(() {
    key = FakeDeviceSendKey();
    memory = MemoryDeviceKeyMemory();
    devices = MockDevices();
    stamper = MockStamper();
    submitted = [];
    keys = 0;
    when(() => stamper.stamp(any())).thenAnswer((_) async => 'passkey-stamp');
  });

  DeviceSendSigner signer() =>
      DeviceSendSigner(key: key, memory: memory, devices: devices, stamper: stamper, newKey: () => 'key-${++keys}');

  Future<Result<String>> submitOk(SendProof proof) async {
    submitted.add(proof);
    return const Ok('sending');
  }

  String deviceStamp() => DeviceStamp.encode(publicKeyHex: FakeDeviceSendKey.publicKey, signatureHex: '3045');

  test("the device stamp is Turnkey's X-Stamp, with sorted keys in unpadded base64url", () {
    final stamp = deviceStamp();
    expect(stamp.contains('='), isFalse);
    final decoded = utf8.decode(base64Url.decode(base64Url.normalize(stamp)));
    expect(decoded, '{"publicKey":"02aa","scheme":"SIGNATURE_SCHEME_TK_API_P256","signature":"3045"}');
  });

  test('an active key signs with the fingerprint only, never the passkey', () async {
    await memory.remember(FakeDeviceSendKey.publicKey);

    final result = await signer().approve(signOnly, submitOk);

    expect(result, isA<Ok<String>>());
    expect(submitted, [DeviceProof(deviceStamp())]);
    expect(key.reasons, [DeviceSendSigner.sendReason]);
    verifyNever(() => stamper.stamp(any()));
  });

  test('the first send has the passkey approve this phone once, then signs with the key', () async {
    when(() => devices.startDeviceKey('02aa', idempotencyKey: any(named: 'idempotencyKey')))
        .thenAnswer((_) async => const Ok(DeviceKeyState(id: 'sdk_1', state: 'pending', approval: keyApproval)));
    when(() => devices.approveDeviceKey('sdk_1', 'passkey-stamp', idempotencyKey: any(named: 'idempotencyKey')))
        .thenAnswer((_) async => const Ok(DeviceKeyState(id: 'sdk_1', state: 'active')));

    await signer().approve(signOnly, submitOk);

    verify(() => stamper.stamp(keyApproval)).called(1);
    verify(() => devices.startDeviceKey('02aa', idempotencyKey: 'key-1')).called(1);
    verify(() => devices.approveDeviceKey('sdk_1', 'passkey-stamp', idempotencyKey: 'key-2')).called(1);
    expect(submitted, [DeviceProof(deviceStamp())]);
    expect(await memory.active(), '02aa');
  });

  test('a key the server already holds as active needs no passkey', () async {
    when(() => devices.startDeviceKey('02aa', idempotencyKey: any(named: 'idempotencyKey')))
        .thenAnswer((_) async => const Ok(DeviceKeyState(id: 'sdk_1', state: 'active')));

    await signer().approve(signOnly, submitOk);

    verifyNever(() => stamper.stamp(any()));
    expect(submitted.single, isA<DeviceProof>());
  });

  test('cancelling the passkey while setting up stops the send, and nothing is submitted', () async {
    when(() => devices.startDeviceKey('02aa', idempotencyKey: any(named: 'idempotencyKey')))
        .thenAnswer((_) async => const Ok(DeviceKeyState(id: 'sdk_1', state: 'pending', approval: keyApproval)));
    when(() => stamper.stamp(keyApproval)).thenThrow(const PasskeyCancelled());

    await expectLater(signer().approve(signOnly, submitOk), throwsA(isA<PasskeyCancelled>()));
    expect(submitted, isEmpty);
  });

  test('cancelling the fingerprint stops the send, and nothing is submitted', () async {
    await memory.remember('02aa');
    key.signFailure = const DeviceKeyCancelled();

    await expectLater(signer().approve(signOnly, submitOk), throwsA(isA<PasskeyCancelled>()));
    expect(submitted, isEmpty);
  });

  test('a lost key, such as after a new fingerprint, falls back to the passkey', () async {
    await memory.remember('02aa');
    key.signFailure = const DeviceKeyMissing();

    await signer().approve(signOnly, submitOk);

    expect(submitted, [const PasskeyProof('passkey-stamp')]);
    expect(await memory.active(), isNull);
  });

  test("the server's 'set up this phone again' drops the key and the passkey approves instead", () async {
    await memory.remember('02aa');
    var calls = 0;
    Future<Result<String>> submit(SendProof proof) async {
      submitted.add(proof);
      return ++calls == 1
          ? const Err(ServerFailure('Set up this iPhone for sending again.', status: 409, code: 'conflict'))
          : const Ok('sending');
    }

    final result = await signer().approve(signOnly, submit);

    expect(result, isA<Ok<String>>());
    expect(submitted.last, const PasskeyProof('passkey-stamp'));
    expect(await memory.active(), isNull);
  });

  test('any other refusal is returned as it is, never signed twice', () async {
    await memory.remember('02aa');
    Future<Result<String>> submit(SendProof proof) async {
      submitted.add(proof);
      return const Err(ServerFailure('Not enough in the wallet.', status: 409, code: 'conflict'));
    }

    final result = await signer().approve(signOnly, submit);

    expect(result, isA<Err<String>>());
    expect(submitted, hasLength(1));
    expect(await memory.active(), '02aa');
  });

  test('anything but a plain signature keeps the passkey', () async {
    await memory.remember('02aa');

    await signer().approve(otherActivity, submitOk);

    expect(submitted, [const PasskeyProof('passkey-stamp')]);
    expect(key.reasons, isEmpty);
  });

  test('a phone that cannot hold a key uses the passkey', () async {
    key.available = false;

    await signer().approve(signOnly, submitOk);

    expect(submitted, [const PasskeyProof('passkey-stamp')]);
    verifyNever(() => devices.startDeviceKey(any(), idempotencyKey: any(named: 'idempotencyKey')));
  });

  test('a failed set-up falls back to the passkey for this send', () async {
    when(() => devices.startDeviceKey('02aa', idempotencyKey: any(named: 'idempotencyKey')))
        .thenAnswer((_) async => const Err(OfflineFailure()));

    await signer().approve(signOnly, submitOk);

    expect(submitted, [const PasskeyProof('passkey-stamp')]);
  });

  test('this phone reads unavailable, not set up or active, and turning off deletes the key', () async {
    final signing = signer();
    key.available = false;
    expect(await signing.thisPhone(), ThisPhone.unavailable);

    key.available = true;
    expect(await signing.thisPhone(), ThisPhone.notSetUp);

    await memory.remember('02aa');
    expect(await signing.thisPhone(), ThisPhone.active);

    await signing.turnOff();
    expect(key.forgotten, 1);
    expect(await signing.thisPhone(), ThisPhone.notSetUp);
  });
}
