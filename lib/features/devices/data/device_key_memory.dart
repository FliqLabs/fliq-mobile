import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../domain/services/device_key_memory.dart';

final class SecureDeviceKeyMemory implements DeviceKeyMemory {
  SecureDeviceKeyMemory([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'fliq.deviceSendKey.active';
  final FlutterSecureStorage _storage;

  @override
  Future<String?> active() async {
    try {
      return await _storage.read(key: _key);
    } on Exception {
      return null;
    }
  }

  @override
  Future<void> remember(String publicKeyHex) => _storage.write(key: _key, value: publicKeyHex);

  @override
  Future<void> forget() => _storage.delete(key: _key);
}

final class MemoryDeviceKeyMemory implements DeviceKeyMemory {
  MemoryDeviceKeyMemory([this._active]);

  String? _active;

  @override
  Future<String?> active() async => _active;

  @override
  Future<void> remember(String publicKeyHex) async => _active = publicKeyHex;

  @override
  Future<void> forget() async => _active = null;
}
