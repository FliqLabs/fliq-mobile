import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/dollar_balance.dart';
import '../../domain/entities/home_rate.dart';
import '../../domain/repositories/balance_repository.dart';
import '../../domain/repositories/rates_repository.dart';

final class HomeState extends Equatable {
  const HomeState({
    this.balance,
    this.isLoading = false,
    this.error,
    this.hidesBalance = false,
    this.arrivedUsd,
    this.rates = const [],
  });

  final DollarBalance? balance;
  final bool isLoading;
  final String? error;
  final bool hidesBalance;
  final double? arrivedUsd;

  /// The live rate for each payout corridor that has answered, in [HomeRate.pillCurrencies] order. Naira first, and
  /// the balance's own naira rate stands in until the rates endpoint answers.
  final List<HomeRate> rates;

  /// What the rate pill can quote: every corridor known, or the balance's naira rate alone.
  List<HomeRate> get pillRates {
    if (rates.isNotEmpty) return rates;
    final naira = balance?.nairaPerDollar;
    return naira == null ? const [] : [HomeRate(currency: 'ngn', perDollar: naira)];
  }

  HomeState copyWith({
    DollarBalance? balance,
    bool? isLoading,
    String? error,
    bool? hidesBalance,
    double? Function()? arrivedUsd,
    List<HomeRate>? rates,
  }) => HomeState(
    balance: balance ?? this.balance,
    isLoading: isLoading ?? this.isLoading,
    error: error,
    hidesBalance: hidesBalance ?? this.hidesBalance,
    arrivedUsd: arrivedUsd == null ? this.arrivedUsd : arrivedUsd(),
    rates: rates ?? this.rates,
  );

  @override
  List<Object?> get props => [balance, isLoading, error, hidesBalance, arrivedUsd, rates];
}

final class HomeCubit extends Cubit<HomeState> {
  HomeCubit(this._balances, {RatesRepository? rates, this.bannerTime = const Duration(seconds: 4)})
    // ignore: prefer_initializing_formals, an optional repository behind a public name
    : _rates = rates,
      super(const HomeState());

  final BalanceRepository _balances;
  final RatesRepository? _rates;
  final Duration bannerTime;
  Timer? _banner;
  var _ownMoney = false;

  /// The next rise in the balance is the person's own money coming back (from Earn), not money arriving.
  void expectOwnMoney() => _ownMoney = true;

  Future<void> refresh() async {
    emit(state.copyWith(isLoading: true));
    final rates = loadRates();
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
    await rates;
  }

  /// Every corridor's rate at once, as the iPhone's `HomeModel.load`. A corridor that fails keeps its last rate.
  Future<void> loadRates() async {
    final rates = _rates;
    if (rates == null) return;
    final answers = await Future.wait([for (final currency in HomeRate.pillCurrencies) rates.rate(currency)]);
    if (isClosed) return;
    final known = <String, HomeRate>{for (final rate in state.rates) rate.currency: rate};
    for (final (index, answer) in answers.indexed) {
      answer.fold((_) {}, (rate) {
        if (rate.perDollar > 0) known[HomeRate.pillCurrencies[index]] = rate;
      });
    }
    emit(state.copyWith(rates: [for (final currency in HomeRate.pillCurrencies) ?known[currency]]));
  }

  @override
  Future<void> close() {
    _banner?.cancel();
    return super.close();
  }

  void toggleHidden() => emit(state.copyWith(hidesBalance: !state.hidesBalance));
}
