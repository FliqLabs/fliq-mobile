import 'dart:convert';
import 'dart:typed_data';

import 'package:bs58/bs58.dart';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../domain/services/start_key.dart';

final class SecureStartKey implements StartKey {
  SecureStartKey([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  static const _seedKey = 'fliq.nearStartKey.seed';
  final FlutterSecureStorage _storage;

  @override
  Future<String> publicKey() async {
    final seed = await _seed();
    final pair = await Ed25519().newKeyPairFromSeed(seed);
    final public = await pair.extractPublicKey();
    return encodePublicKey(Uint8List.fromList(public.bytes));
  }

  Future<List<int>> _seed() async {
    final stored = await _storage.read(key: _seedKey);
    if (stored != null) return base64Decode(stored);
    final pair = await Ed25519().newKeyPair();
    final seed = await pair.extractPrivateKeyBytes();
    await _storage.write(key: _seedKey, value: base64Encode(seed));
    return seed;
  }

  static String encodePublicKey(Uint8List bytes) => 'ed25519:${base58.encode(bytes)}';
}

final class MemoryStartKey implements StartKey {
  const MemoryStartKey([this.value = 'ed25519:FXXrTXiKWpXj1R6r4pfDPbLfjnMsutWPhUjMsvMdhR9i']);

  final String value;

  @override
  Future<String> publicKey() async => value;
}
