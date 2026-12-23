import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../home/domain/repositories/balance_repository.dart';
import '../../../identity/domain/entities/identity_words.dart';
import '../../../identity/domain/entities/kyc.dart';
import '../../../send/domain/entities/saved_bank.dart';
import '../../../send/domain/repositories/recipients_repository.dart';
import '../../domain/entities/bank_top_up.dart';
import '../../domain/repositories/top_up_repository.dart';

enum AddMoneyStage { amount, identity, paying, finished }

/// Add money from a Nigerian bank into the dollar balance, as the iPhone's NairaTopUpModel: a naira amount, a
/// one-time identity check when the partner asks for it, the account to pay, then the top-up followed until the
/// dollars land or it closes.
final class AddMoneyState extends Equatable {
  const AddMoneyState({
    this.amount = '',
    this.stage = AddMoneyStage.amount,
    this.topUp,
    this.isBusy = false,
    this.error,
    this.needsIdentity = false,
    this.identity,
    this.rate,
    this.ownBank,
    this.verifiedName,
  });

  static const maxNaira = 5000000;

  /// About $1.40: below this the provider's fees eat most of it. The API refuses less too.
  static const minNaira = 2000;
  static const quickAmounts = [10000, 50000, 200000, 1000000];
  static final _dollars = NumberFormat('#,##0.00', 'en_US');

  static const _keep = Object();

  /// Digits only, as typed.
  final String amount;
  final AddMoneyStage stage;
  final BankTopUp? topUp;
  final bool isBusy;
  final String? error;

  /// The identity details are not saved yet, so they are asked for before the bank details.
  final bool needsIdentity;

  /// What is typed on the identity step, when the partner asked for it mid-way.
  final Kyc? identity;

  /// Naira for one dollar at the live rate, for the estimate shown while typing. The order sets the exact amount.
  final double? rate;

  /// Refunds go back to a bank in your own name.
  final SavedBank? ownBank;

  /// The name verified on this phone, so the pay screen can say whose account to pay from.
  final String? verifiedName;

  int get typed => int.tryParse(amount) ?? 0;

  int? get naira => typed >= minNaira && typed <= maxNaira ? typed : null;

  bool get isOverLimit => typed > maxNaira;

  bool get isUnderMinimum => typed > 0 && typed < minNaira;

  bool get canContinue => naira != null && stage == AddMoneyStage.amount && !isBusy;

  /// Roughly what lands, at the live rate.
  String get youGet {
    if (amount.isEmpty || isOverLimit) return r'$0.00';
    final rate = this.rate;
    if (rate == null || rate <= 0 || typed <= 0) return 'Checking the rate';
    return 'About \$${_dollars.format(typed / rate)}';
  }

  String get buttonTitle {
    if (isBusy) return 'Getting bank details';
    if (isOverLimit) return '₦5,000,000 at most per top-up';
    if (isUnderMinimum) return '₦2,000 at least';
    final naira = this.naira;
    if (naira == null) return 'Enter an amount';
    if (ownBank == null) return 'Add your bank to continue';
    return needsIdentity ? 'Verify, then add ₦${NumberFormat('#,##0', 'en_US').format(naira)}' : 'Get bank details';
  }

  AddMoneyState copyWith({
    String? amount,
    AddMoneyStage? stage,
    BankTopUp? topUp,
    bool? isBusy,
    Object? error = _keep,
    bool? needsIdentity,
    Kyc? identity,
    double? rate,
    SavedBank? ownBank,
    String? verifiedName,
  }) => AddMoneyState(
    amount: amount ?? this.amount,
    stage: stage ?? this.stage,
    topUp: topUp ?? this.topUp,
    isBusy: isBusy ?? this.isBusy,
    error: identical(error, _keep) ? this.error : error as String?,
    needsIdentity: needsIdentity ?? this.needsIdentity,
    identity: identity ?? this.identity,
    rate: rate ?? this.rate,
    ownBank: ownBank ?? this.ownBank,
    verifiedName: verifiedName ?? this.verifiedName,
  );

  @override
  List<Object?> get props => [
    amount,
    stage,
    topUp,
    isBusy,
    error,
    needsIdentity,
    identity,
    rate,
    ownBank,
    verifiedName,
  ];
}

final class AddMoneyCubit extends Cubit<AddMoneyState> {
  AddMoneyCubit(this._topUps, {this._recipients, this._balances, this.pollEvery = const Duration(seconds: 5)})
    : super(const AddMoneyState());

  final TopUpRepository _topUps;
  final RecipientsRepository? _recipients;
  final BalanceRepository? _balances;
  final Duration pollEvery;
  Timer? _poll;

  /// Whether identity is still needed, the bank refunds go to, and the live rate, all at once.
  Future<void> load() async {
    final (kyc, banks, rate) = await (
      _topUps.kycStatus(),
      _recipients?.savedBanks() ?? Future.value(const Ok(<SavedBank>[])),
      _rate(),
    ).wait;
    if (isClosed) return;
    emit(
      state.copyWith(
        needsIdentity: kyc.fold((_) => state.needsIdentity, (status) => status == KycStatus.required),
        ownBank: banks.fold((_) => null, (list) => list.where((bank) => bank.isOwn).firstOrNull),
        rate: rate,
      ),
    );
  }

  Future<double?> _rate() async {
    final balance = await _balances?.balance();
    return balance?.fold((_) => null, (value) => value.nairaPerDollar);
  }

  void amountChanged(String text) {
    final digits = text.replaceAll(RegExp(r'\D'), '').replaceFirst(RegExp('^0+'), '');
    if (digits.length > 8) return;
    emit(state.copyWith(amount: digits, error: null));
  }

  void pickAmount(int naira) => amountChanged('$naira');

  void backToAmount() => emit(state.copyWith(stage: AddMoneyStage.amount, error: null));

  void identityChanged(Kyc identity) => emit(state.copyWith(identity: identity));

  /// Saved from the Verify sheet: the next top-up goes straight to the bank details.
  void identitySaved(String name) => emit(state.copyWith(needsIdentity: false, verifiedName: name));

  void ownBankAdded(SavedBank bank) => emit(state.copyWith(ownBank: bank));

  Future<Result<void>> saveIdentity(Kyc kyc) => _topUps.saveKyc(kyc);

  Future<void> start() async {
    if (!state.canContinue) return;
    await _create(null);
  }

  Future<void> confirmIdentity() async {
    final identity = state.identity;
    if (state.stage != AddMoneyStage.identity || state.isBusy || identity == null || !identity.isComplete) return;
    await _create(identity);
  }

  Future<void> _create(Kyc? kyc) async {
    emit(state.copyWith(isBusy: true));
    final result = await _topUps.create(state.naira!, kyc: kyc);
    if (isClosed) return;
    result.fold(_failed, (topUp) {
      emit(
        state.copyWith(
          stage: AddMoneyStage.paying,
          topUp: topUp,
          isBusy: false,
          error: null,
          needsIdentity: kyc == null ? null : false,
          verifiedName: kyc?.fullName,
        ),
      );
      _watch();
    });
  }

  void _failed(Failure failure) {
    if (IdentityWords.isNeeded(failure)) {
      return emit(
        state.copyWith(
          stage: AddMoneyStage.identity,
          isBusy: false,
          error: null,
          needsIdentity: true,
          identity: state.identity ?? Kyc.blank(),
        ),
      );
    }
    emit(
      state.copyWith(
        isBusy: false,
        error: failure is ServerFailure ? failure.message : "We couldn't get bank details just now. Try again.",
      ),
    );
  }

  void _watch() {
    _poll?.cancel();
    _poll = Timer.periodic(pollEvery, (_) => check());
  }

  /// Asks where the top-up is until it lands, is sent back, or the account expires.
  Future<void> check() async {
    final current = state.topUp;
    if (current == null || state.stage != AddMoneyStage.paying) return;
    final result = await _topUps.status(current.id);
    result.fold((_) {}, (topUp) {
      if (isClosed) return;
      if (topUp.state.isOpen) return emit(state.copyWith(topUp: topUp));
      _poll?.cancel();
      emit(state.copyWith(stage: AddMoneyStage.finished, topUp: topUp));
    });
  }

  @override
  Future<void> close() {
    _poll?.cancel();
    return super.close();
  }
}
