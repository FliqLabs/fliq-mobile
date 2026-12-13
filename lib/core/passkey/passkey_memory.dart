import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class PasskeyMemory {
  Future<List<String>> ids();
  Future<void> remember(String id);
  Future<void> forget();
}

final class SecurePasskeyMemory implements PasskeyMemory {
  SecurePasskeyMemory([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'fliq.passkey.id';
  final FlutterSecureStorage _storage;

  @override
  Future<List<String>> ids() async {
    try {
      final id = await _storage.read(key: _key);
      return id == null ? const [] : [id];
    } on Exception {
      return const [];
    }
  }

  @override
  Future<void> remember(String id) => _storage.write(key: _key, value: id);

  @override
  Future<void> forget() => _storage.delete(key: _key);
}

final class MemoryPasskeyMemory implements PasskeyMemory {
  MemoryPasskeyMemory([this._id]);

  String? _id;

  @override
  Future<List<String>> ids() async => _id == null ? const [] : [_id!];

  @override
  Future<void> remember(String id) async => _id = id;

  @override
  Future<void> forget() async => _id = null;
}
