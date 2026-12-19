/// Whether this phone can send with its own key.
enum ThisPhone {
  /// Android 10 or older, or no fingerprint or screen lock: the passkey signs every send.
  unavailable,

  /// The key is not approved yet. The first send, or Set up, asks the passkey once.
  notSetUp,

  /// Sends ask for the fingerprint or screen lock only.
  active,
}
