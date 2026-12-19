import '../../../../core/network/api_client.dart';
import '../../../../core/passkey/approval.dart';
import '../../domain/entities/device_key_state.dart';
import '../../domain/entities/device_session.dart';

final class DevicesRemoteDataSource {
  const DevicesRemoteDataSource(this._api);

  /// The name Turnkey and the server keep with the key.
  static const deviceName = 'Android phone';

  final ApiClient _api;

  Future<DeviceKeyState> startDeviceKey(String publicKeyHex, {required String key}) async => _keyState(
    await _api.post(
      '/money/device-keys',
      body: {'public_key': publicKeyHex, 'name': deviceName},
      headers: {'Idempotency-Key': key},
    ),
  );

  Future<DeviceKeyState> approveDeviceKey(String id, String stamp, {required String key}) async => _keyState(
    await _api.post('/money/device-keys/$id/approve', body: {'stamp': stamp}, headers: {'Idempotency-Key': key}),
  );

  Future<List<DeviceSession>> sessions() async {
    final json = await _api.get('/sessions');
    return [
      for (final item in (json['items'] as List<dynamic>).cast<Json>())
        DeviceSession(
          id: item['session_id'] as String,
          device: item['device'] as String,
          current: item['current'] as bool? ?? false,
          createdAt: DateTime.parse(item['created_at'] as String),
          lastActiveAt: DateTime.parse(item['last_active_at'] as String),
        ),
    ];
  }

  Future<void> signOut(String sessionId) => _api.delete('/sessions/$sessionId');

  static DeviceKeyState _keyState(Json json) {
    final approval = json['approval'];
    return DeviceKeyState(
      id: json['device_key_id'] as String,
      state: json['state'] as String,
      approval: approval is Json
          ? Approval(
              body: approval['body'] as String,
              rpId: approval['rp_id'] as String,
              credentialIds: (approval['credential_ids'] as List<dynamic>).cast<String>(),
            )
          : null,
    );
  }
}
