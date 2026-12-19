import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/dollar_balance.dart';
import '../../domain/repositories/balance_repository.dart';

final class HomeState extends Equatable {
  const HomeState({this.balance, this.isLoading = false, this.error, this.hidesBalance = false, this.arrivedUsd});

  final DollarBalance? balance;
  final bool isLoading;
  final String? error;
  final bool hidesBalance;
  final double? arrivedUsd;

  HomeState copyWith({
    DollarBalance? balance,
    bool? isLoading,
    String? error,
    bool? hidesBalance,
    double? Function()? arrivedUsd,
  }) => HomeState(
    balance: balance ?? this.balance,
    isLoading: isLoading ?? this.isLoading,
    error: error,
    hidesBalance: hidesBalance ?? this.hidesBalance,
    arrivedUsd: arrivedUsd == null ? this.arrivedUsd : arrivedUsd(),
  );

  @override
  List<Object?> get props => [balance, isLoading, error, hidesBalance, arrivedUsd];
}

final class HomeCubit extends Cubit<HomeState> {
  HomeCubit(this._balances, {this.bannerTime = const Duration(seconds: 4)}) : super(const HomeState());

  final BalanceRepository _balances;
  final Duration bannerTime;
  Timer? _banner;
  var _ownMoney = false;

  /// The next rise in the balance is the person's own money coming back (from Earn), not money arriving.
  void expectOwnMoney() => _ownMoney = true;

  Future<void> refresh() async {
    emit(state.copyWith(isLoading: true));
    final result = await _balances.balance();
    result.fold((failure) => emit(state.copyWith(isLoading: false, error: failure.message)), (balance) {
      final before = double.tryParse(state.balance?.usd ?? '');
      final gained = (double.tryParse(balance.usd) ?? 0) - (before ?? 0);
      final arrived = before != null && gained >= 0.01 && !_ownMoney;
      if (before != null && gained >= 0.01) _ownMoney = false;
      emit(state.copyWith(isLoading: false, balance: balance, arrivedUsd: arrived ? () => gained : null));
      if (arrived) {
        _banner?.cancel();
        _banner = Timer(bannerTime, () {
          if (!isClosed) emit(state.copyWith(arrivedUsd: () => null));
        });
      }
    });
  }

  @override
  Future<void> close() {
    _banner?.cancel();
    return super.close();
  }

  void toggleHidden() => emit(state.copyWith(hidesBalance: !state.hidesBalance));
}
