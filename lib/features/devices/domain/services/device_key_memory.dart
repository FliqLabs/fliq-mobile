/// Which public key the passkey approved for this account, so a send knows the key is active without asking.
abstract interface class DeviceKeyMemory {
  Future<String?> active();
  Future<void> remember(String publicKeyHex);
  Future<void> forget();
}
