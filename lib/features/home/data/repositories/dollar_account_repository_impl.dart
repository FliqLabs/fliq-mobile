import '../../../../core/error/guard.dart';
import '../../../../core/error/result.dart';
import '../../../auth/domain/entities/passkey_challenge.dart';
import '../../../receive/domain/entities/money_wallet.dart';
import '../../domain/repositories/dollar_account_repository.dart';
import '../datasources/dollar_account_remote_data_source.dart';

final class DollarAccountRepositoryImpl implements DollarAccountRepository {
  const DollarAccountRepositoryImpl(this._remote);

  final DollarAccountRemoteDataSource _remote;

  @override
  Future<Result<PasskeyChallenge>> options() => guard(_remote.options);

  @override
  Future<Result<MoneyWallet>> create(String challengeId, Map<String, dynamic> credential) =>
      guard(() => _remote.create(challengeId, credential));
}
