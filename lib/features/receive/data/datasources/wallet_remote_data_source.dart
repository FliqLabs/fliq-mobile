import '../../../../core/network/api_client.dart';
import '../../domain/entities/money_wallet.dart';

final class WalletRemoteDataSource {
  const WalletRemoteDataSource(this._api);

  final ApiClient _api;

  Future<MoneyWallet> wallet() async => read(await _api.get('/money/wallet'));

  static MoneyWallet read(Json json) => MoneyWallet(
    address: json['address'] as String,
    balance: json['balance'] as String,
    canReceive: json['can_receive'] as bool,
  );
}
