import '../../../../core/error/result.dart';
import '../../../auth/domain/entities/passkey_challenge.dart';
import '../../../receive/domain/entities/money_wallet.dart';

/// Sets up the dollar account for an account that has none yet: the passkey options, then the account itself.
abstract interface class DollarAccountRepository {
  Future<Result<PasskeyChallenge>> options();
  Future<Result<MoneyWallet>> create(String challengeId, Map<String, dynamic> credential);
}
