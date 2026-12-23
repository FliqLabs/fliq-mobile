import '../../../../core/error/guard.dart';
import '../../../../core/error/result.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/saved_wallet.dart';
import '../../domain/entities/wallet_chain.dart';
import '../../domain/repositories/wallet_book_repository.dart';

/// `GET /wallets` and `POST /wallets`.
final class WalletBookRepositoryImpl implements WalletBookRepository {
  const WalletBookRepositoryImpl(this._api);

  final ApiClient _api;

  static SavedWallet wallet(Json json) => SavedWallet(
    walletId: json['wallet_id'] as String,
    label: json['label'] as String,
    chain: json['chain'] as String,
    address: json['address'] as String,
  );

  @override
  Future<Result<List<SavedWallet>>> saved() => guard(() async {
    final json = await _api.get('/wallets');
    return (json['items'] as List<dynamic>).cast<Json>().map(wallet).toList();
  });

  @override
  Future<Result<SavedWallet>> save({required String label, required WalletChain chain, required String address}) =>
      guard(
        () async => wallet(
          await _api.post(
            '/wallets',
            body: {'label': label.trim(), 'chain': chain.code, 'address': address, 'token': chain.token},
          ),
        ),
      );

  @override
  Future<Result<WalletSendProgress>> progress(String sendId) => guard(() async {
    final json = await _api.get('/money/sends/$sendId');
    return WalletSendProgress(state: json['state'] as String, signature: json['signature'] as String?);
  });

  @override
  Future<Result<String>> crossing(String crossingId) =>
      guard(() async => (await _api.get('/sends/$crossingId'))['state'] as String);
}
