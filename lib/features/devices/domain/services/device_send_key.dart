/// The fingerprint or screen lock was cancelled: nothing is signed.
final class DeviceKeyCancelled implements Exception {
  const DeviceKeyCancelled();
}

/// This phone has no usable key, for example after a new fingerprint was added. The passkey signs instead.
final class DeviceKeyMissing implements Exception {
  const DeviceKeyMissing();
}

/// This phone's own signing key, kept in the Android Keystore. Each signature asks for the fingerprint or screen lock.
abstract interface class DeviceSendKey {
  /// The phone can hold the key: Android 11 or later, with a strong fingerprint or a screen lock.
  Future<bool> isAvailable();

  /// The key's compressed P-256 public key in hex, made on first use. Null where the phone can't hold one.
  Future<String?> publicKeyHex();

  /// Asks for the fingerprint or screen lock and signs [body]. Returns the DER signature in hex.
  Future<String> sign(String body, {required String reason});

  /// Deletes the key from this phone. Nothing on this phone can sign with it again.
  Future<void> forget();
}
