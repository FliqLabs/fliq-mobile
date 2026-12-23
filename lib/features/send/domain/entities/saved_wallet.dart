import 'package:equatable/equatable.dart';

import 'wallet_chain.dart';

/// A wallet the user named so they can send to it again, as `GET /wallets` lists it.
final class SavedWallet extends Equatable {
  const SavedWallet({required this.walletId, required this.label, required this.chain, required this.address});

  final String walletId;
  final String label;
  final String chain;
  final String address;

  WalletChain? get network => WalletChain.of(chain);

  String get shortAddress => SendAddress.short(address);

  bool matches(String typed) {
    final query = typed.toLowerCase();
    return label.toLowerCase().contains(query) || address.toLowerCase().contains(query);
  }

  @override
  List<Object?> get props => [walletId, label, chain, address];
}
