import 'package:fliq/core/google/google_account_key.dart';

/// Turnkey's documented example key, so tests read against a known public key and nonce.
final class FakeGoogleAccountKey implements GoogleAccountKey {
  FakeGoogleAccountKey({this.failure});

  static const publicKey = '0394e549c71fa99dd5cf752fba623090be314949b74e4cdf7ca72031dd638e281a';
  static const nonce = '1663bba492a323085b13895634a3618792c4ec6896f3c34ef3c26396df22ef82';
  static const signature = '3045022100aa02201bb';

  /// Thrown by [publicKeyHex] when set, as a phone whose secure storage is broken would.
  final Object? failure;
  final signed = <String>[];

  @override
  Future<String> publicKeyHex() async {
    if (failure case final failure?) throw failure;
    return publicKey;
  }

  @override
  Future<String> sign(String body) async {
    signed.add(body);
    return signature;
  }
}
