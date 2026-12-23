import 'package:fliq/features/send/domain/entities/send_target.dart';
import 'package:fliq/features/send/domain/entities/wallet_chain.dart';
import 'package:flutter_test/flutter_test.dart';

const _solana = '7xKXtg2CW87d97TXJSDpbD5jBkheTqA83TZRuJosgAsU';
const _evm = '0x52908400098527886E0F7030069857D2E4169EE7';
const _tron = 'TR7NHqjeKQxGTCi8q8ZY4pL8otSzgjLj6t';

void main() {
  test('a pasted address picks its own network, except 0x which fits several', () {
    expect(WalletChain.guess(_solana), WalletChain.solana);
    expect(WalletChain.guess(_tron), WalletChain.tron);
    expect(WalletChain.guess(_evm), isNull);
    expect(WalletChain.guess('hello'), isNull);
  });

  test('a wrong network says which one it is, in plain words', () {
    expect(SendAddress.problem(_solana, WalletChain.solana), isNull);
    expect(SendAddress.problem(_evm, WalletChain.base), isNull);
    expect(SendAddress.problem(_tron, WalletChain.tron), isNull);
    expect(
      SendAddress.problem(_evm, WalletChain.solana),
      "That's a Base or Ethereum address. Choose Base above to send it there.",
    );
    expect(SendAddress.problem(_tron, WalletChain.base), "That's a Tron address. Choose Tron above to send it there.");
    expect(
      SendAddress.problem('TR7NHqjeKQxGTCi8q8ZY4pL8otSzgjLj6u', WalletChain.tron),
      'That Tron address has a typo. Copy it again.',
    );
    expect(SendAddress.problem('', WalletChain.solana), '');
  });

  test('a pasted wallet is read as a wallet, not a person', () {
    expect(SendTarget.read(_evm), isA<WalletTarget>());
    expect(SendTarget.read(_solana), isA<WalletTarget>());
  });
}
