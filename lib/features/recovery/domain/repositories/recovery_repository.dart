import '../../../../core/error/result.dart';
import '../entities/passkey.dart';

abstract interface class RecoveryRepository {
  /// Every passkey on the account, newest first.
  Future<Result<List<Passkey>>> passkeys();
}
