import 'dart:typed_data';

import 'package:fliq/features/onboarding/data/secure_start_key.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Storage extends Mock implements FlutterSecureStorage {}

void main() {
  final nearKey = RegExp(r'^ed25519:[1-9A-HJ-NP-Za-km-z]{43,44}$');

  late _Storage storage;
  late Map<String, String> kept;

  setUp(() {
    storage = _Storage();
    kept = {};
    when(() => storage.read(key: any(named: 'key'))).thenAnswer((call) async => kept[call.namedArguments[#key]]);
    when(() => storage.write(key: any(named: 'key'), value: any(named: 'value'))).thenAnswer((call) async {
      kept[call.namedArguments[#key] as String] = call.namedArguments[#value] as String;
    });
  });

  test('makes a NEAR key the server accepts and keeps it for next time', () async {
    final keys = SecureStartKey(storage);
    final first = await keys.publicKey();
    final second = await SecureStartKey(storage).publicKey();

    expect(first, matches(nearKey));
    expect(second, first);
    expect(kept, hasLength(1));
  });

  test('two phones never share a key', () async {
    final other = <String, String>{};
    final otherStorage = _Storage();
    when(() => otherStorage.read(key: any(named: 'key'))).thenAnswer((call) async => other[call.namedArguments[#key]]);
    when(() => otherStorage.write(key: any(named: 'key'), value: any(named: 'value'))).thenAnswer((call) async {
      other[call.namedArguments[#key] as String] = call.namedArguments[#value] as String;
    });

    expect(await SecureStartKey(storage).publicKey(), isNot(await SecureStartKey(otherStorage).publicKey()));
  });

  test('encodes the public key the way NEAR writes it', () {
    final bytes = Uint8List.fromList(List<int>.generate(32, (i) => i + 1));
    expect(SecureStartKey.encodePublicKey(bytes), matches(nearKey));
  });
}
