import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Whether the account on this phone was signed in with Google, so sends know to sign with this phone's own key
/// rather than ask for a passkey. Kept next to the passkey memory. Signing out forgets it; the key stays.
abstract interface class GoogleAccountMemory {
  Future<bool> isGoogle();
  Future<void> remember();
  Future<void> forget();
}

final class SecureGoogleAccountMemory implements GoogleAccountMemory {
  SecureGoogleAccountMemory([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  static const storageKey = 'fliq.google.account';
  final FlutterSecureStorage _storage;

  @override
  Future<bool> isGoogle() async {
    try {
      return await _storage.read(key: storageKey) == 'true';
    } on Exception {
      return false;
    }
  }

  @override
  Future<void> remember() => _storage.write(key: storageKey, value: 'true');

  @override
  Future<void> forget() => _storage.delete(key: storageKey);
}

final class MemoryGoogleAccountMemory implements GoogleAccountMemory {
  MemoryGoogleAccountMemory([this._google = false]);

  bool _google;

  @override
  Future<bool> isGoogle() async => _google;

  @override
  Future<void> remember() async => _google = true;

  @override
  Future<void> forget() async => _google = false;
}
