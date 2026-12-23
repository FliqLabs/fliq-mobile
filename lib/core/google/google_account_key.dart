import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:pointycastle/export.dart';

/// This phone's own P-256 key for an account signed in with Google. Google's ID token is bound to it through the
/// nonce, the API makes the dollar account guarded by it, and each send is signed with it. It needs no screen lock,
/// so it works for people whose phones have none and who cannot use a passkey.
abstract interface class GoogleAccountKey {
  /// The compressed SEC1 public key, 33 bytes as 66 lowercase hex characters. Made on first use, then kept.
  Future<String> publicKeyHex();

  /// Signs the exact bytes of [body] with ECDSA over SHA-256. Returns the DER signature in lowercase hex.
  Future<String> sign(String body);
}

/// What Google's ID token must carry so the API knows the token was asked for by this key.
abstract final class GoogleNonce {
  /// The hex SHA-256 of the public key's hex text, as Turnkey's OAuth flow expects.
  static String of(String publicKeyHex) => crypto.sha256.convert(utf8.encode(publicKeyHex)).toString();
}

/// The private scalar lives in the phone's secure storage, so the same phone comes back with the same key after a
/// sign out. Signing is RFC 6979 deterministic ECDSA with a low-s signature, as Turnkey's own stampers make.
final class SecureGoogleAccountKey implements GoogleAccountKey {
  SecureGoogleAccountKey([FlutterSecureStorage? storage, Random? random])
    : _storage = storage ?? const FlutterSecureStorage(),
      _random = random ?? Random.secure();

  static const storageKey = 'fliq.googleAccountKey.private';
  static final ECDomainParameters _curve = ECCurve_secp256r1();

  final FlutterSecureStorage _storage;
  final Random _random;

  @override
  Future<String> publicKeyHex() async => _hex((_curve.G * await _scalar())!.getEncoded(true));

  @override
  Future<String> sign(String body) async {
    final signer = ECDSASigner(SHA256Digest(), HMac(SHA256Digest(), 64))
      ..init(true, PrivateKeyParameter<ECPrivateKey>(ECPrivateKey(await _scalar(), _curve)));
    final signature = (signer.generateSignature(Uint8List.fromList(utf8.encode(body))) as ECSignature).normalize(
      _curve,
    );
    return _hex(derSignature(signature.r, signature.s));
  }

  Future<BigInt> _scalar() async {
    final stored = await _storage.read(key: storageKey);
    if (stored != null) return BigInt.parse(stored, radix: 16);
    final scalar = _newScalar();
    await _storage.write(key: storageKey, value: scalar.toRadixString(16).padLeft(64, '0'));
    return scalar;
  }

  /// A uniform scalar in [1, n-1]: 32 random bytes, drawn again on the rare miss.
  BigInt _newScalar() {
    while (true) {
      final bytes = Uint8List.fromList(List.generate(32, (_) => _random.nextInt(256)));
      final candidate = BigInt.parse(_hex(bytes), radix: 16);
      if (candidate > BigInt.zero && candidate < _curve.n) return candidate;
    }
  }

  /// `SEQUENCE { INTEGER r, INTEGER s }`, each integer minimal with a leading zero where the top bit is set.
  static Uint8List derSignature(BigInt r, BigInt s) {
    final body = [..._derInteger(r), ..._derInteger(s)];
    return Uint8List.fromList([0x30, ..._derLength(body.length), ...body]);
  }

  static List<int> _derInteger(BigInt value) {
    var hex = value.toRadixString(16);
    if (hex.length.isOdd) hex = '0$hex';
    final bytes = <int>[for (var i = 0; i < hex.length; i += 2) int.parse(hex.substring(i, i + 2), radix: 16)];
    if (bytes.first & 0x80 != 0) bytes.insert(0, 0);
    return [0x02, ..._derLength(bytes.length), ...bytes];
  }

  static List<int> _derLength(int length) => length < 0x80 ? [length] : [0x81, length];

  static String _hex(Uint8List bytes) => bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}
