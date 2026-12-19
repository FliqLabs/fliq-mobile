import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// A passcode's salt and PBKDF2 hash, as stored. Like the iPhone: PBKDF2-HMAC-SHA256, 16-byte salt, 32-byte key.
/// The round count is stored with it, so it can change later without breaking passcodes already set.
final class HashedPasscode {
  const HashedPasscode({required this.salt, required this.hash, required this.rounds});

  factory HashedPasscode.decode(String raw) {
    final [rounds, salt, hash] = raw.split(':');
    return HashedPasscode(salt: base64Decode(salt), hash: base64Decode(hash), rounds: int.parse(rounds));
  }

  final Uint8List salt;
  final Uint8List hash;
  final int rounds;

  String encode() => '$rounds:${base64Encode(salt)}:${base64Encode(hash)}';
}

final class PasscodeHasher {
  /// Fewer rounds than the iPhone's 100,000: Dart's SHA-256 is slower than CommonCrypto, and the lock screen must
  /// open the moment the sixth digit is in. The hash also sits in Keystore-encrypted storage.
  const PasscodeHasher({this.rounds = 30000, this.background = true});

  final int rounds;

  /// Hash on a background isolate. Tests turn this off to stay inside fake time.
  final bool background;

  Future<HashedPasscode> hash(String digits) async {
    final random = Random.secure();
    final salt = Uint8List.fromList(List.generate(16, (_) => random.nextInt(256)));
    return HashedPasscode(salt: salt, hash: await _derive(digits, salt, rounds), rounds: rounds);
  }

  Future<bool> matches(String digits, HashedPasscode stored) async {
    final derived = await _derive(digits, stored.salt, stored.rounds);
    var difference = derived.length ^ stored.hash.length;
    for (var i = 0; i < min(derived.length, stored.hash.length); i++) {
      difference |= derived[i] ^ stored.hash[i];
    }
    return difference == 0;
  }

  /// Off the UI isolate, so the keypad never stutters while the hash runs.
  Future<Uint8List> _derive(String digits, Uint8List salt, int rounds) {
    if (!background) return Future.value(pbkdf2(utf8.encode(digits), salt, rounds));
    return Isolate.run(() => pbkdf2(utf8.encode(digits), salt, rounds));
  }

  /// PBKDF2-HMAC-SHA256 with a single 32-byte block.
  static Uint8List pbkdf2(List<int> password, List<int> salt, int rounds) {
    final hmac = Hmac(sha256, password);
    var block = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
    final out = Uint8List.fromList(block);
    for (var round = 1; round < rounds; round++) {
      block = hmac.convert(block).bytes;
      for (var i = 0; i < out.length; i++) {
        out[i] ^= block[i];
      }
    }
    return out;
  }
}
