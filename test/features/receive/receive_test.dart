import 'package:bloc_test/bloc_test.dart';
import 'package:fliq/core/error/failure.dart';
import 'package:fliq/core/error/result.dart';
import 'package:fliq/features/receive/data/datasources/wallet_remote_data_source.dart';
import 'package:fliq/features/receive/domain/entities/money_wallet.dart';
import 'package:fliq/features/receive/domain/repositories/wallet_repository.dart';
import 'package:fliq/features/receive/presentation/cubit/receive_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Wallets extends Mock implements WalletRepository {}

void main() {
  const wallet = MoneyWallet(address: 'TestAddress111', balance: '0.00', canReceive: true);

  test('reads the wallet', () {
    expect(WalletRemoteDataSource.read({'address': 'TestAddress111', 'balance': '0.00', 'can_receive': true}), wallet);
  });

  late _Wallets wallets;
  setUp(() => wallets = _Wallets());

  blocTest<ReceiveCubit, ReceiveState>(
    'loads the address',
    setUp: () => when(() => wallets.wallet()).thenAnswer((_) async => const Ok(wallet)),
    build: () => ReceiveCubit(wallets),
    act: (cubit) => cubit.load(),
    expect: () => [const ReceiveState(isLoading: true), const ReceiveState(wallet: wallet)],
  );

  blocTest<ReceiveCubit, ReceiveState>(
    'says when it cannot',
    setUp: () =>
        when(() => wallets.wallet()).thenAnswer((_) async => const Err(ServerFailure('Not found', status: 404))),
    build: () => ReceiveCubit(wallets),
    act: (cubit) => cubit.load(),
    expect: () => [const ReceiveState(isLoading: true), const ReceiveState(error: 'Not found')],
  );
}
