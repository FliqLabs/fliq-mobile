import '../../../../core/error/result.dart';
import '../entities/money_wallet.dart';

abstract interface class WalletRepository {
  Future<Result<MoneyWallet>> wallet();
}
