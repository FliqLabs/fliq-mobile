import '../../../../core/error/result.dart';
import '../entities/saved_wallet.dart';
import '../entities/wallet_chain.dart';

/// The wallets the user named, kept on the server so every phone and the web see them.
abstract interface class WalletBookRepository {
  Future<Result<List<SavedWallet>>> saved();
  Future<Result<SavedWallet>> save({required String label, required WalletChain chain, required String address});

  /// Where a dollar send is on Solana: `GET /money/sends/{id}`.
  Future<Result<WalletSendProgress>> progress(String sendId);

  /// Where a send to another network is: `GET /sends/{id}`, one of awaiting, moving, delivered, refunded, failed,
  /// expired.
  Future<Result<String>> crossing(String crossingId);
}

/// A send's state on Solana, with its signature once known.
final class WalletSendProgress {
  const WalletSendProgress({required this.state, this.signature});

  /// prepared, submitted, confirmed or failed.
  final String state;
  final String? signature;

  bool get isConfirmed => state == 'confirmed';
  bool get isFailed => state == 'failed';
}
