import 'dart:convert';

import 'package:fliq/core/error/result.dart';
import 'package:fliq/core/google/google_account_memory.dart';
import 'package:fliq/core/google/google_send_signer.dart';
import 'package:fliq/core/passkey/approval.dart';
import 'package:fliq/core/passkey/passkey_stamper.dart';
import 'package:fliq/core/passkey/send_proof.dart';
import 'package:fliq/core/passkey/send_signer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'google_fakes.dart';

class _Stamper extends Mock implements PasskeyStamper {}

void main() {
  const approval = Approval(body: '{"type":"ACTIVITY_TYPE_SIGN_TRANSACTION_V2"}', rpId: 'fliq.cash', credentialIds: []);
  late FakeGoogleAccountKey key;
  late MemoryGoogleAccountMemory memory;
  late _Stamper stamper;
  late List<SendProof> submitted;

  setUpAll(() => registerFallbackValue(approval));

  setUp(() {
    key = FakeGoogleAccountKey();
    memory = MemoryGoogleAccountMemory();
    stamper = _Stamper();
    submitted = [];
    when(() => stamper.stamp(any())).thenAnswer((_) async => 'passkey-stamp');
  });

  GoogleSendSigner signer() => GoogleSendSigner(key: key, memory: memory, otherwise: PasskeySendSigner(stamper));

  Future<Result<String>> submit(SendProof proof) async {
    submitted.add(proof);
    return const Ok('sending');
  }

  test("a Google account sends the device stamp signed by this phone's key, never the passkey", () async {
    await memory.remember();

    final result = await signer().approve(approval, submit);

    expect(result, const Ok('sending'));
    expect(key.signed, [approval.body]);
    verifyNever(() => stamper.stamp(any()));
    final proof = submitted.single as DeviceProof;
    expect(proof.body.keys, ['device_stamp']);
    final stamp = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(proof.stamp))));
    expect(stamp, {
      'publicKey': FakeGoogleAccountKey.publicKey,
      'scheme': 'SIGNATURE_SCHEME_TK_API_P256',
      'signature': FakeGoogleAccountKey.signature,
    });
  });

  test('any other account signs as before', () async {
    await signer().approve(approval, submit);

    expect(submitted, [const PasskeyProof('passkey-stamp')]);
    expect(key.signed, isEmpty);
  });

  test('signing out forgets the Google flag, so the next account is asked for its passkey', () async {
    await memory.remember();
    await memory.forget();

    await signer().approve(approval, submit);

    expect(submitted, [const PasskeyProof('passkey-stamp')]);
  });
}
