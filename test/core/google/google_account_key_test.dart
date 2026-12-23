import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:fliq/core/google/google_account_key.dart';
import 'package:fliq/features/devices/domain/entities/device_stamp.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pointycastle/asn1.dart';
import 'package:pointycastle/export.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  Uint8List bytes(String hex) =>
      Uint8List.fromList([for (var i = 0; i < hex.length; i += 2) int.parse(hex.substring(i, i + 2), radix: 16)]);

  test("the nonce is the hex SHA-256 of the public key's hex text, as in Turnkey's docs", () {
    expect(
      GoogleNonce.of('0394e549c71fa99dd5cf752fba623090be314949b74e4cdf7ca72031dd638e281a'),
      '1663bba492a323085b13895634a3618792c4ec6896f3c34ef3c26396df22ef82',
    );
  });

  test('the public key is a compressed P-256 point in lowercase hex, kept across restarts', () async {
    final key = SecureGoogleAccountKey(const FlutterSecureStorage(), Random(7));
    final publicKey = await key.publicKeyHex();

    expect(publicKey, hasLength(66));
    expect(publicKey, matches(RegExp(r'^0[23][0-9a-f]{64}$')));
    expect(await SecureGoogleAccountKey(const FlutterSecureStorage(), Random(99)).publicKeyHex(), publicKey);
    expect(await const FlutterSecureStorage().read(key: SecureGoogleAccountKey.storageKey), hasLength(64));
  });

  test('two phones get two keys', () async {
    final first = await SecureGoogleAccountKey(const FlutterSecureStorage(), Random(1)).publicKeyHex();
    FlutterSecureStorage.setMockInitialValues({});
    final second = await SecureGoogleAccountKey(const FlutterSecureStorage(), Random(2)).publicKeyHex();
    expect(first, isNot(second));
  });

  test('a stamp over the body verifies against the public key, with a DER low-s signature', () async {
    final key = SecureGoogleAccountKey(const FlutterSecureStorage(), Random(3));
    const body = '{"type":"ACTIVITY_TYPE_SIGN_TRANSACTION_V2","parameters":{"x":1}}';
    final publicKey = await key.publicKeyHex();
    final signatureHex = await key.sign(body);

    final stamp = DeviceStamp.encode(publicKeyHex: publicKey, signatureHex: signatureHex);
    final decoded = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(stamp)))) as Map<String, dynamic>;
    expect(decoded, {'publicKey': publicKey, 'scheme': 'SIGNATURE_SCHEME_TK_API_P256', 'signature': signatureHex});
    expect(stamp, isNot(contains('=')));

    final der = ASN1Parser(bytes(signatureHex)).nextObject() as ASN1Sequence;
    final r = (der.elements![0] as ASN1Integer).integer!;
    final s = (der.elements![1] as ASN1Integer).integer!;
    final curve = ECCurve_secp256r1();
    expect(s <= curve.n >> 1, isTrue, reason: 'low-s');

    final point = curve.curve.decodePoint(bytes(publicKey))!;
    final verifier = ECDSASigner(SHA256Digest())..init(false, PublicKeyParameter<ECPublicKey>(ECPublicKey(point, curve)));
    expect(verifier.verifySignature(Uint8List.fromList(utf8.encode(body)), ECSignature(r, s)), isTrue);
    expect(verifier.verifySignature(Uint8List.fromList(utf8.encode('$body ')), ECSignature(r, s)), isFalse);
    // Deterministic: the same body signs the same way, so a retry sends the same bytes.
    expect(await key.sign(body), signatureHex);
  });

  test('DER integers carry a leading zero when the top bit is set, and none otherwise', () {
    final der = SecureGoogleAccountKey.derSignature(BigInt.parse('ff', radix: 16), BigInt.from(0x7f));
    expect(der, [0x30, 0x07, 0x02, 0x02, 0x00, 0xff, 0x02, 0x01, 0x7f]);
  });
}
