/// The NEAR key this phone brings to the account it claims. The server makes the account with this as its only
/// full-access key, so the key is made here, kept here, and never leaves the phone.
abstract interface class StartKey {
  /// "ed25519:" followed by the base58 public key. Made once and reused on every later call.
  Future<String> publicKey();
}
