import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/dollar_balance.dart';
import '../../domain/repositories/balance_repository.dart';

final class HomeState extends Equatable {
  const HomeState({this.balance, this.isLoading = false, this.error, this.hidesBalance = false});

  final DollarBalance? balance;
  final bool isLoading;
  final String? error;
  final bool hidesBalance;

  HomeState copyWith({DollarBalance? balance, bool? isLoading, String? error, bool? hidesBalance}) => HomeState(
    balance: balance ?? this.balance,
    isLoading: isLoading ?? this.isLoading,
    error: error,
    hidesBalance: hidesBalance ?? this.hidesBalance,
  );

  @override
  List<Object?> get props => [balance, isLoading, error, hidesBalance];
}

final class HomeCubit extends Cubit<HomeState> {
  HomeCubit(this._balances) : super(const HomeState());

  final BalanceRepository _balances;

  Future<void> refresh() async {
    emit(state.copyWith(isLoading: true));
    final result = await _balances.balance();
    result.fold(
      (failure) => emit(state.copyWith(isLoading: false, error: failure.message)),
      (balance) => emit(state.copyWith(isLoading: false, balance: balance)),
    );
  }

  void toggleHidden() => emit(state.copyWith(hidesBalance: !state.hidesBalance));
}
