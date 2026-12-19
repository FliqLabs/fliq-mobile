import '../../../../core/error/result.dart';
import '../entities/device_key_state.dart';
import '../entities/device_session.dart';

abstract interface class DevicesRepository {
  /// Asking again for the same key returns the same request, or active.
  Future<Result<DeviceKeyState>> startDeviceKey(String publicKeyHex, {required String idempotencyKey});

  Future<Result<DeviceKeyState>> approveDeviceKey(String id, String stamp, {required String idempotencyKey});

  Future<Result<List<DeviceSession>>> sessions();

  Future<Result<void>> signOut(String sessionId);
}
