/// Which biometric the phone has, for button titles and icons.
enum BiometricKind {
  fingerprint('fingerprint'),
  face('face unlock'),
  other('biometrics');

  const BiometricKind(this.name);

  /// Lowercase, to sit inside a sentence: "Unlock with fingerprint".
  final String name;
}

/// The phone's own unlock: fingerprint or face, and the screen lock (PIN, pattern or password) behind it.
abstract interface class Biometrics {
  /// A fingerprint or face is enrolled and can be used.
  Future<bool> isAvailable();

  /// The phone has a screen lock or a biometric, so it can confirm it is the owner at all.
  Future<bool> canAuthenticate();

  Future<BiometricKind> kind();

  /// Asks for a fingerprint or face. With [allowDeviceCredential], the screen lock works too.
  Future<bool> authenticate(String reason, {required bool allowDeviceCredential});
}
