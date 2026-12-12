import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/money_wallet.dart';
import '../../domain/repositories/wallet_repository.dart';

final class ReceiveState extends Equatable {
  const ReceiveState({this.wallet, this.isLoading = false, this.error});

  final MoneyWallet? wallet;
  final bool isLoading;
  final String? error;

  @override
  List<Object?> get props => [wallet, isLoading, error];
}

final class ReceiveCubit extends Cubit<ReceiveState> {
  ReceiveCubit(this._wallets) : super(const ReceiveState());

  final WalletRepository _wallets;

  Future<void> load() async {
    emit(const ReceiveState(isLoading: true));
    final wallet = await _wallets.wallet();
    wallet.fold(
      (failure) => emit(ReceiveState(error: failure.message)),
      (wallet) => emit(ReceiveState(wallet: wallet)),
    );
  }
}
