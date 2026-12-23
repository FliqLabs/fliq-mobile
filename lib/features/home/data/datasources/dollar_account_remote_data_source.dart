import '../../../../core/network/api_client.dart';
import '../../../auth/domain/entities/passkey_challenge.dart';
import '../../../receive/data/datasources/wallet_remote_data_source.dart';
import '../../../receive/domain/entities/money_wallet.dart';

/// `POST /money/wallet/options` and `POST /money/wallet`, as the iPhone's `walletOptions` and `createWallet`.
final class DollarAccountRemoteDataSource {
  const DollarAccountRemoteDataSource(this._api);

  final ApiClient _api;

  Future<PasskeyChallenge> options() async {
    final json = await _api.post('/money/wallet/options');
    return PasskeyChallenge(challengeId: json['challenge_id'] as String, options: json['options'] as Json);
  }

  Future<MoneyWallet> create(String challengeId, Json credential) async => WalletRemoteDataSource.read(
    await _api.post('/money/wallet', body: {'challenge_id': challengeId, 'credential': credential}),
  );
}
