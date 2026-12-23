import '../../features/devices/domain/entities/device_stamp.dart';
import '../error/result.dart';
import '../passkey/approval.dart';
import '../passkey/send_proof.dart';
import '../passkey/send_signer.dart';
import 'google_account_key.dart';
import 'google_account_memory.dart';

/// An account signed in with Google has no passkey: its dollar account is guarded by this phone's own key, so every
/// approval is signed with that key and sent as the device stamp. Any other account signs as before.
final class GoogleSendSigner implements SendSigner {
  const GoogleSendSigner({required this._key, required this._memory, required this._otherwise});

  final GoogleAccountKey _key;
  final GoogleAccountMemory _memory;
  final SendSigner _otherwise;

  @override
  Future<Result<T>> approve<T>(Approval approval, Future<Result<T>> Function(SendProof proof) submit) async {
    if (!await _memory.isGoogle()) return _otherwise.approve(approval, submit);
    final publicKey = await _key.publicKeyHex();
    final signature = await _key.sign(approval.body);
    return submit(DeviceProof(DeviceStamp.encode(publicKeyHex: publicKey, signatureHex: signature)));
  }
}
