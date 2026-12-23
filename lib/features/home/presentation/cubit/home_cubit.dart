import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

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
    this.shown = DisplayCurrency.usd,
  });

  final DollarBalance? balance;
  final bool isLoading;
  final String? error;
  final bool hidesBalance;
  final double? arrivedUsd;

  /// The live rate for each payout corridor that has answered, in [HomeRate.pillCurrencies] order. Naira first, and
  /// the balance's own naira rate stands in until the rates endpoint answers.
  final List<HomeRate> rates;

  /// Dollars, or a local currency at the live payout rate. Remembered on this phone, as on the iPhone.
  final DisplayCurrency shown;

  /// The rate for the local currency being shown, or null while dollars are shown or its rate hasn't landed.
  HomeRate? get localRate {
    final local = shown.local;
    if (local == null) return null;
    return pillRates.where((rate) => rate.currency == local).firstOrNull;
  }

  /// What the balance would pay out in the shown currency at the live rate, rounded down so it never promises more.
  int? get localBalance {
    final rate = localRate;
    final usd = double.tryParse(balance?.usd ?? '');
    if (rate == null || usd == null) return null;
    return (usd * rate.perDollar).floor();
  }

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
    DisplayCurrency? shown,
  }) => HomeState(
    balance: balance ?? this.balance,
    isLoading: isLoading ?? this.isLoading,
    error: error,
    hidesBalance: hidesBalance ?? this.hidesBalance,
    arrivedUsd: arrivedUsd == null ? this.arrivedUsd : arrivedUsd(),
    rates: rates ?? this.rates,
    shown: shown ?? this.shown,
  );

  @override
  List<Object?> get props => [balance, isLoading, error, hidesBalance, arrivedUsd, rates, shown];
}

final class HomeCubit extends Cubit<HomeState> {
  HomeCubit(
    this._balances, {
    RatesRepository? rates,
    HomePreferences? preferences,
    this.bannerTime = const Duration(seconds: 4),
  })
    // ignore: prefer_initializing_formals, optional parts behind public names
    : _rates = rates,
       // ignore: prefer_initializing_formals
       _preferences = preferences,
       super(const HomeState());

  final BalanceRepository _balances;
  final RatesRepository? _rates;
  final HomePreferences? _preferences;
  var _restored = false;
  final Duration bannerTime;
  Timer? _banner;
  var _ownMoney = false;

  /// The next rise in the balance is the person's own money coming back (from Earn), not money arriving.
  void expectOwnMoney() => _ownMoney = true;

  Future<void> refresh() async {
    await _restore();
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

  /// The hidden balance and the currency shown, as this phone last had them.
  Future<void> _restore() async {
    final preferences = _preferences;
    if (preferences == null || _restored) return;
    _restored = true;
    final (hidden, shown) = await (preferences.hidesBalance(), preferences.shown()).wait;
    if (isClosed) return;
    emit(state.copyWith(hidesBalance: hidden, shown: shown));
  }

  void toggleHidden() {
    emit(state.copyWith(hidesBalance: !state.hidesBalance));
    unawaited(_preferences?.saveHidesBalance(state.hidesBalance));
  }

  void show(DisplayCurrency currency) {
    emit(state.copyWith(shown: currency));
    unawaited(_preferences?.saveShown(currency));
  }
}

/// What the balance on Home is shown in. The iPhone's DisplayCurrency.
enum DisplayCurrency {
  usd('US dollar', null),
  ngn('Naira', 'ngn'),
  kes('Kenyan shilling', 'kes');

  const DisplayCurrency(this.title, this.local);

  final String title;

  /// Null for dollars, which need no rate.
  final String? local;

  String get symbol => local == null ? r'$' : HomeRate.symbolFor(local!);

  static DisplayCurrency parse(String? value) =>
      values.firstWhere((currency) => currency.name == value, orElse: () => DisplayCurrency.usd);
}

/// Home's choices kept on this phone: whether the balance is hidden and the currency it is shown in.
abstract interface class HomePreferences {
  Future<bool> hidesBalance();
  Future<DisplayCurrency> shown();
  Future<void> saveHidesBalance(bool hidden);
  Future<void> saveShown(DisplayCurrency currency);
}

/// Kept next to the appearance choice, in the phone's secure storage the app already uses.
final class SecureHomePreferences implements HomePreferences {
  SecureHomePreferences([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  static const _hidden = 'fliq.home.hidesBalance';
  static const _shown = 'fliq.display.currency';
  final FlutterSecureStorage _storage;

  Future<String?> _read(String key) async {
    try {
      return await _storage.read(key: key);
    } on Exception {
      return null;
    }
  }

  Future<void> _write(String key, String value) async {
    try {
      await _storage.write(key: key, value: value);
    } on Exception {
      return;
    }
  }

  @override
  Future<bool> hidesBalance() async => await _read(_hidden) == 'true';

  @override
  Future<DisplayCurrency> shown() async => DisplayCurrency.parse(await _read(_shown));

  @override
  Future<void> saveHidesBalance(bool hidden) => _write(_hidden, '$hidden');

  @override
  Future<void> saveShown(DisplayCurrency currency) => _write(_shown, currency.name);
}

final class MemoryHomePreferences implements HomePreferences {
  MemoryHomePreferences({this.hidden = false, this.currency = DisplayCurrency.usd});

  bool hidden;
  DisplayCurrency currency;

  @override
  Future<bool> hidesBalance() async => hidden;

  @override
  Future<DisplayCurrency> shown() async => currency;

  @override
  Future<void> saveHidesBalance(bool hidden) async => this.hidden = hidden;

  @override
  Future<void> saveShown(DisplayCurrency currency) async => this.currency = currency;
}
