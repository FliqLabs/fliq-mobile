import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../../core/network/idempotency_key.dart';
import '../../../../core/passkey/approval.dart';
import '../../../../core/passkey/passkey_stamper.dart';
import '../../../../core/passkey/send_proof.dart';
import '../../../../core/passkey/send_signer.dart';
import '../entities/device_key_state.dart';
import '../entities/device_stamp.dart';
import '../entities/this_phone.dart';
import '../repositories/devices_repository.dart';
import 'device_key_memory.dart';
import 'device_send_key.dart';

/// The passkey approves this phone's key once, then each send asks for the fingerprint or screen lock only, as the
/// iPhone does with Face ID. Where the phone can't hold a key, or the key was lost, the passkey signs as before.
final class DeviceSendSigner implements SendSigner {
  DeviceSendSigner({
    required this._key,
    required this._memory,
    required this._devices,
    required this._stamper,
    String Function()? newKey,
  }) : _newKey = newKey ?? newIdempotencyKey;

  static const sendReason = 'Approve this send';

  /// The server's answer when the key it holds for this phone is no longer active.
  static const notActive = 'Set up this';

  final DeviceSendKey _key;
  final DeviceKeyMemory _memory;
  final DevicesRepository _devices;
  final PasskeyStamper _stamper;
  final String Function() _newKey;

  Future<ThisPhone> thisPhone() async {
    if (!await _key.isAvailable()) return ThisPhone.unavailable;
    final publicKey = await _key.publicKeyHex();
    if (publicKey == null) return ThisPhone.unavailable;
    return await _memory.active() == publicKey ? ThisPhone.active : ThisPhone.notSetUp;
  }

  /// Approves this phone's key with the passkey, now. True once it is active.
  /// Throws [PasskeyCancelled] when the passkey sheet is cancelled.
  Future<bool> setUp() async => await _readyKey() != null;

  /// Deletes this phone's key, so sends ask for the passkey again.
  Future<void> turnOff() async {
    await _key.forget();
    await _memory.forget();
  }

  @override
  Future<Result<T>> approve<T>(Approval approval, Future<Result<T>> Function(SendProof proof) submit) async {
    final device = DeviceStamp.isSignOnly(approval.body) ? await _readyKey() : null;
    if (device == null) return _withPasskey(approval, submit);

    final String signature;
    try {
      signature = await _key.sign(approval.body, reason: sendReason);
    } on DeviceKeyCancelled {
      throw const PasskeyCancelled();
    } on DeviceKeyMissing {
      await _memory.forget();
      return _withPasskey(approval, submit);
    }
    final result = await submit(DeviceProof(DeviceStamp.encode(publicKeyHex: device, signatureHex: signature)));
    if (result case Err(failure: ServerFailure(status: 409, :final message)) when message.contains(notActive)) {
      // Only the server's "this key is not active" answer drops the key. A wallet refusal is also a 409.
      await _memory.forget();
      return _withPasskey(approval, submit);
    }
    return result;
  }

  Future<Result<T>> _withPasskey<T>(Approval approval, Future<Result<T>> Function(SendProof proof) submit) async =>
      submit(PasskeyProof(await _stamper.stamp(approval)));

  /// The active key, or one the passkey approves now, once. Null when it can't be set up: the passkey signs.
  /// Saying no to the passkey stops the send, so the person is never asked twice for one payment.
  Future<String?> _readyKey() async {
    if (!await _key.isAvailable()) return null;
    final publicKey = await _key.publicKeyHex();
    if (publicKey == null) return null;
    if (await _memory.active() == publicKey) return publicKey;

    final started = await _devices.startDeviceKey(publicKey, idempotencyKey: _newKey());
    if (started case Err()) return null;
    var state = (started as Ok<DeviceKeyState>).value;
    if (!state.isActive) {
      final approval = state.approval;
      if (approval == null) return null;
      final String stamp;
      try {
        stamp = await _stamper.stamp(approval);
      } on PasskeyCancelled {
        rethrow;
      } on Object {
        return null;
      }
      final approved = await _devices.approveDeviceKey(state.id, stamp, idempotencyKey: _newKey());
      if (approved case Err()) return null;
      state = (approved as Ok<DeviceKeyState>).value;
    }
    if (!state.isActive) return null;
    await _memory.remember(publicKey);
    return publicKey;
  }
}
