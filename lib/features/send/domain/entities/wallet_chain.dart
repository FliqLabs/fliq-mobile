import 'dart:typed_data';

import 'package:bs58/bs58.dart';
import 'package:crypto/crypto.dart';

/// The networks a dollar send to a wallet reaches, as the iPhone's WalletChain on the dollar account. The user always
/// pays in USDC; Tron and BNB Chain get USDT.
enum WalletChain {
  solana('Solana', 'a few seconds', 1),
  base('Base', 'under a minute', 100),
  arbitrum('Arbitrum', 'under a minute', 100),
  polygon('Polygon', 'under a minute', 100),
  ethereum('Ethereum', 'under a minute', 1000),
  bnb('BNB Chain', 'under a minute', 100),
  tron('Tron', 'about a minute', 1000);

  const WalletChain(this.label, this.eta, this.minimumCents);

  /// The network's name, as people know it.
  final String label;

  /// About how long a send takes to land there.
  final String eta;

  /// The smallest send worth making there: below it the network fee would eat most of it.
  final int minimumCents;

  String get code => name;

  String get logo => 'assets/logos/chains/$name.png';

  /// What arrives there.
  String get token => this == tron || this == bnb ? 'usdt' : 'usdc';

  bool get isCrossing => this != solana;

  /// Networks that share 0x addresses: one address works on all of them, so the person picks which.
  static const evm = [base, arbitrum, polygon, ethereum, bnb];

  static WalletChain? of(String? code) => values.where((chain) => chain.code == code).firstOrNull;

  /// The network an address plainly belongs to, so a pasted address picks its own. An 0x address fits Base and BNB
  /// Chain alike, so it says nothing.
  static WalletChain? guess(String address) {
    final trimmed = address.trim();
    if (trimmed.isEmpty || trimmed.startsWith('0x')) return null;
    if (SendAddress.isTron(trimmed)) return tron;
    if (SendAddress.problem(trimmed, solana) == null) return solana;
    return null;
  }
}

/// Checks a pasted wallet address against a network, in the iPhone's words.
abstract final class SendAddress {
  static final _base58 = RegExp(r'^[1-9A-HJ-NP-Za-km-z]+$');
  static final _hex = RegExp(r'^[0-9a-fA-F]{40}$');

  /// Why an address can't be sent to on a network, or null when it can. Empty means nothing has been typed yet.
  static String? problem(String address, WalletChain chain) {
    if (address.isEmpty) return '';
    switch (chain) {
      case WalletChain.solana:
        if (address.startsWith('0x')) return "That's a Base or Ethereum address. Choose Base above to send it there.";
        if (isTron(address)) return "That's a Tron address. Choose Tron above to send it there.";
        final shaped = address.length >= 32 && address.length <= 44 && _base58.hasMatch(address);
        return shaped && _decode(address)?.length == 32 ? null : "That isn't a Solana address.";
      case WalletChain.base || WalletChain.bnb || WalletChain.arbitrum || WalletChain.polygon || WalletChain.ethereum:
        if (isTron(address)) return "That's a Tron address. Choose Tron above to send it there.";
        return isEvm(address) ? null : "That isn't a ${chain.label} address. It starts with 0x and has 42 characters.";
      case WalletChain.tron:
        if (address.startsWith('0x')) {
          return "That's a Base or BNB Chain address. Choose one of those above to send it there.";
        }
        if (address.startsWith('T') && address.length == 34 && _base58.hasMatch(address) && !isTron(address)) {
          return 'That Tron address has a typo. Copy it again.';
        }
        return isTron(address) ? null : "That isn't a Tron address. It starts with T and has 34 characters.";
    }
  }

  static bool isEvm(String address) => address.startsWith('0x') && _hex.hasMatch(address.substring(2));

  /// Base58Check: 0x41, 20 bytes, then the first 4 bytes of a double SHA-256 of those 21.
  static bool isTron(String address) {
    if (!address.startsWith('T') || address.length != 34) return false;
    final bytes = _decode(address);
    if (bytes == null || bytes.length != 25 || bytes[0] != 0x41) return false;
    final check = sha256.convert(sha256.convert(bytes.sublist(0, 21)).bytes).bytes.sublist(0, 4);
    for (var i = 0; i < 4; i++) {
      if (check[i] != bytes[21 + i]) return false;
    }
    return true;
  }

  /// "7xKX…9fGh".
  static String short(String address) {
    final head = address.startsWith('0x') ? 6 : 4;
    return address.length > head + 6
        ? '${address.substring(0, head)}…${address.substring(address.length - 4)}'
        : address;
  }

  static Uint8List? _decode(String text) {
    if (!_base58.hasMatch(text)) return null;
    try {
      return base58.decode(text);
    } on Object {
      return null;
    }
  }
}
