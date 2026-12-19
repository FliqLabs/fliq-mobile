import 'package:equatable/equatable.dart';

enum DepositGroup {
  dollars,
  bitcoin,
  coins,
  near;

  static DepositGroup? read(String value) => switch (value) {
    'dollars' => dollars,
    'bitcoin' => bitcoin,
    'coins' => coins,
    'near' => near,
    _ => null,
  };
}

/// A token on a chain money can come in from, as `GET /deposits/sources` lists it.
final class DepositSource extends Equatable {
  const DepositSource({
    required this.tokenId,
    required this.chainId,
    required this.group,
    this.minimum = '0',
    this.etaSeconds = 35,
    this.available = true,
  });

  /// USDC on Solana: the dollar wallet's own address. Nothing to reserve, no minimum, no fee.
  static const solana = DepositSource(tokenId: 'usdc', chainId: 'solana', group: DepositGroup.dollars, etaSeconds: 30);

  static const _chainNames = {'near': 'NEAR', 'bnb': 'BNB Smart Chain', 'monad': 'Monad'};
  static const _chainLogos = {'arbitrum', 'base', 'bnb', 'ethereum', 'near', 'optimism', 'polygon', 'solana', 'tron'};

  final String tokenId;
  final String chainId;
  final DepositGroup group;

  /// Smallest amount the address takes, in the token.
  final String minimum;
  final int etaSeconds;
  final bool available;

  String get id => '$tokenId-$chainId';
  String get token => tokenId.toUpperCase();
  String get chain => _chainNames[chainId] ?? '${chainId[0].toUpperCase()}${chainId.substring(1)}';
  bool get isSolanaWallet => id == solana.id;

  /// "~35s" or "~2 min".
  String get eta => etaSeconds < 60 ? '~${etaSeconds}s' : '~${(etaSeconds / 60).round()} min';

  String? get chainLogo => _chainLogos.contains(chainId) ? 'assets/logos/chains/$chainId.png' : null;

  @override
  List<Object?> get props => [tokenId, chainId, group, minimum, etaSeconds, available];
}
