import '../../../../core/error/guard.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/device_key_state.dart';
import '../../domain/entities/device_session.dart';
import '../../domain/repositories/devices_repository.dart';
import '../datasources/devices_remote_data_source.dart';

final class DevicesRepositoryImpl implements DevicesRepository {
  const DevicesRepositoryImpl(this._remote);

  final DevicesRemoteDataSource _remote;

  @override
  Future<Result<DeviceKeyState>> startDeviceKey(String publicKeyHex, {required String idempotencyKey}) =>
      guard(() => _remote.startDeviceKey(publicKeyHex, key: idempotencyKey));

  @override
  Future<Result<DeviceKeyState>> approveDeviceKey(String id, String stamp, {required String idempotencyKey}) =>
      guard(() => _remote.approveDeviceKey(id, stamp, key: idempotencyKey));

  @override
  Future<Result<List<DeviceSession>>> sessions() => guard(_remote.sessions);

  @override
  Future<Result<void>> signOut(String sessionId) => guard(() => _remote.signOut(sessionId));
}
