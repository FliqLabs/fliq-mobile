import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Where the lock keeps its choices and the passcode's salted hash. The passcode itself is never stored.
abstract interface class LockStore {
  Future<Map<String, String>> readAll();
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

/// Android Keystore-backed storage, the same place the session lives.
final class SecureLockStore implements LockStore {
  SecureLockStore([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  static const _prefix = 'fliq.lock.';
  final FlutterSecureStorage _storage;

  @override
  Future<Map<String, String>> readAll() async {
    try {
      final all = await _storage.readAll();
      return {
        for (final MapEntry(:key, :value) in all.entries)
          if (key.startsWith(_prefix)) key.substring(_prefix.length): value,
      };
    } on Exception {
      return const {};
    }
  }

  @override
  Future<void> write(String key, String value) async {
    try {
      await _storage.write(key: '$_prefix$key', value: value);
    } on Exception {
      return;
    }
  }

  @override
  Future<void> delete(String key) async {
    try {
      await _storage.delete(key: '$_prefix$key');
    } on Exception {
      return;
    }
  }
}

final class MemoryLockStore implements LockStore {
  MemoryLockStore([Map<String, String>? values]) : values = {...?values};

  final Map<String, String> values;

  @override
  Future<Map<String, String>> readAll() async => {...values};

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}
