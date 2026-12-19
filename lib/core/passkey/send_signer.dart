import '../error/result.dart';
import 'approval.dart';
import 'passkey_stamper.dart';
import 'send_proof.dart';

/// Approves a drafted send. Throws [PasskeyCancelled] when the person says no, so nothing is sent.
abstract interface class SendSigner {
  Future<Result<T>> approve<T>(Approval approval, Future<Result<T>> Function(SendProof proof) submit);
}

/// Every send signed by the passkey.
final class PasskeySendSigner implements SendSigner {
  const PasskeySendSigner(this._stamper);

  final PasskeyStamper _stamper;

  @override
  Future<Result<T>> approve<T>(Approval approval, Future<Result<T>> Function(SendProof proof) submit) async =>
      submit(PasskeyProof(await _stamper.stamp(approval)));
}
