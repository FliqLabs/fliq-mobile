import '../../../../core/error/guard.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/money_wallet.dart';
import '../../domain/repositories/wallet_repository.dart';
import '../datasources/wallet_remote_data_source.dart';

final class WalletRepositoryImpl implements WalletRepository {
  const WalletRepositoryImpl(this._remote);

  final WalletRemoteDataSource _remote;

  @override
  Future<Result<MoneyWallet>> wallet() => guard(_remote.wallet);
}
