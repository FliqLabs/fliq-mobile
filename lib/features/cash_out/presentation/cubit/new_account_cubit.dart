import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../pay/domain/entities/payee.dart';
import '../../../send/domain/entities/institution.dart';
import '../../../send/domain/entities/verified_account.dart';
import '../../domain/entities/payout_country.dart';
import '../../domain/repositories/payout_accounts_repository.dart';

final class NewAccountState extends Equatable {
  const NewAccountState({
    this.country = PayoutCountry.ng,
    this.institutions = const [],
    this.institution,
    this.number = '',
    this.isLoadingBanks = false,
    this.isVerifying = false,
    this.verified,
    this.isSaving = false,
    this.saved,
    this.error,
  });

  final PayoutCountry country;
  final List<Institution> institutions;
  final Institution? institution;
  final String number;
  final bool isLoadingBanks;
  final bool isVerifying;
  final VerifiedAccount? verified;
  final bool isSaving;

  /// Set once the account is saved, so the screen moves on to the amount.
  final BankPayee? saved;
  final String? error;

  bool get isComplete => country.takes(number);

  bool get canContinue => verified != null && !isSaving;

  NewAccountState copyWith({
    PayoutCountry? country,
    List<Institution>? institutions,
    Institution? Function()? institution,
    String? number,
    bool? isLoadingBanks,
    bool? isVerifying,
    VerifiedAccount? Function()? verified,
    bool? isSaving,
    BankPayee? saved,
    String? error,
  }) => NewAccountState(
    country: country ?? this.country,
    institutions: institutions ?? this.institutions,
    institution: institution == null ? this.institution : institution(),
    number: number ?? this.number,
    isLoadingBanks: isLoadingBanks ?? this.isLoadingBanks,
    isVerifying: isVerifying ?? this.isVerifying,
    verified: verified == null ? this.verified : verified(),
    isSaving: isSaving ?? this.isSaving,
    saved: saved ?? this.saved,
    error: error,
  );

  @override
  List<Object?> get props => [
    country,
    institutions,
    institution,
    number,
    isLoadingBanks,
    isVerifying,
    verified,
    isSaving,
    saved,
    error,
  ];
}

/// A bank or mobile money account typed in and confirmed by its bank before anything is sent, as on the iPhone's
/// New account.
final class NewAccountCubit extends Cubit<NewAccountState> {
  NewAccountCubit(this._accounts, {this.pause = const Duration(milliseconds: 800)}) : super(const NewAccountState());

  final PayoutAccountsRepository _accounts;

  /// A number that can be shorter than the longest is checked after this pause in typing.
  final Duration pause;

  /// Which check is on screen. A newer one takes over, and the older one's answer is dropped.
  int _check = 0;

  Future<void> load() async {
    final country = state.country;
    emit(state.copyWith(isLoadingBanks: true));
    final listed = await _accounts.institutions(country);
    if (isClosed || state.country != country) return;
    listed.fold(
      (failure) => emit(state.copyWith(isLoadingBanks: false, error: failure.message)),
      (list) => emit(
        state.copyWith(
          isLoadingBanks: false,
          institutions: list,
          institution: () => list.contains(state.institution) ? state.institution : list.firstOrNull,
        ),
      ),
    );
  }

  Future<void> chooseCountry(PayoutCountry country) async {
    if (country == state.country) return;
    _check++;
    emit(NewAccountState(country: country));
    await load();
  }

  Future<void> pickInstitution(Institution institution) async {
    if (institution == state.institution) return;
    _check++;
    emit(state.copyWith(institution: () => institution, verified: () => null, isVerifying: false));
    if (state.isComplete) await verify();
  }

  Future<void> numberChanged(String typed) async {
    final digits = typed.replaceAll(RegExp(r'\D'), '');
    final number = digits.length > state.country.maxDigits ? digits.substring(0, state.country.maxDigits) : digits;
    if (number == state.number) return;
    final mine = ++_check;
    emit(state.copyWith(number: number, verified: () => null, isVerifying: false));
    if (!state.isComplete) return;
    if (number.length < state.country.maxDigits) {
      await Future<void>.delayed(pause);
      if (mine != _check || isClosed) return;
    }
    await verify();
  }

  /// Asks the picked bank for the name on the account.
  Future<void> verify() async {
    final institution = state.institution;
    if (institution == null || !state.isComplete || state.verified != null) return;
    final mine = ++_check;
    final country = state.country;
    final number = state.number;
    emit(state.copyWith(isVerifying: true));
    final result = await _accounts.verify(country, bankCode: institution.code, number: number);
    if (isClosed || mine != _check) return;
    result.fold(
      (_) =>
          emit(state.copyWith(isVerifying: false, error: "We couldn't confirm this account with ${institution.name}.")),
      (account) => emit(state.copyWith(isVerifying: false, verified: () => account.withLogo(institution.logoKey))),
    );
  }

  /// Cash-outs go to saved accounts by their id, so a new account is saved first.
  Future<void> save() async {
    final verified = state.verified;
    if (verified == null || state.isSaving) return;
    emit(state.copyWith(isSaving: true));
    final saved = await _accounts.save(state.country, verified);
    if (isClosed) return;
    saved.fold(
      (failure) => emit(state.copyWith(isSaving: false, error: failure.message)),
      (bank) => emit(
        state.copyWith(
          isSaving: false,
          saved: BankPayee(
            recipientId: bank.recipientId,
            accountName: bank.accountName,
            bankName: bank.bankName,
            last4: bank.last4,
            logoKey: bank.logoKey ?? verified.logoKey,
            country: state.country.code,
          ),
        ),
      ),
    );
  }

  @override
  Future<void> close() {
    _check++;
    return super.close();
  }
}
