import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../send/domain/entities/institution.dart';
import '../../../send/domain/entities/saved_bank.dart';
import '../../../send/domain/entities/send_method.dart';
import '../../../send/domain/entities/verified_account.dart';
import '../../../send/domain/services/account_guess.dart';
import '../../domain/entities/payout_country.dart';
import '../../domain/repositories/payout_accounts_repository.dart';

final class AccountEntryState extends Equatable {
  const AccountEntryState({
    this.country = PayoutCountry.ng,
    this.method = SendMethod.bank,
    this.institutions = const [],
    this.institution,
    this.number = '',
    this.verified,
    this.isVerifying = false,
    this.error,
    this.ruledOut = const {},
    this.asking = const [],
    this.isSaving = false,
  });

  final PayoutCountry country;
  final SendMethod method;
  final List<Institution> institutions;
  final Institution? institution;
  final String number;
  final VerifiedAccount? verified;
  final bool isVerifying;
  final String? error;

  /// Banks this number was checked with and that didn't know it, so they aren't offered again.
  final Set<Institution> ruledOut;

  /// The banks being asked right now, while the bank finds itself.
  final List<Institution> asking;
  final bool isSaving;

  int get maxLength => country.maxDigits;

  bool get isComplete => country.takes(number);

  /// A Nigerian number is checked as soon as its tenth digit lands. A Kenyan one can be shorter, so it waits for a pause.
  bool get checksOnLastDigit => number.length == maxLength;

  /// The banks or networks this method pays.
  List<Institution> get providers => institutions
      .where((institution) => method == SendMethod.mobileMoney ? institution.isMobileMoney : !institution.isMobileMoney)
      .toList();

  List<Institution> get guesses => AccountGuess.rank(number, providers, country: country, method: method);

  AccountEntryState copyWith({
    PayoutCountry? country,
    SendMethod? method,
    List<Institution>? institutions,
    Institution? Function()? institution,
    String? number,
    VerifiedAccount? Function()? verified,
    bool? isVerifying,
    String? Function()? error,
    Set<Institution>? ruledOut,
    List<Institution>? asking,
    bool? isSaving,
  }) => AccountEntryState(
    country: country ?? this.country,
    method: method ?? this.method,
    institutions: institutions ?? this.institutions,
    institution: institution == null ? this.institution : institution(),
    number: number ?? this.number,
    verified: verified == null ? this.verified : verified(),
    isVerifying: isVerifying ?? this.isVerifying,
    error: error == null ? this.error : error(),
    ruledOut: ruledOut ?? this.ruledOut,
    asking: asking ?? this.asking,
    isSaving: isSaving ?? this.isSaving,
  );

  @override
  List<Object?> get props => [
    country,
    method,
    institutions,
    institution,
    number,
    verified,
    isVerifying,
    error,
    ruledOut,
    asking,
    isSaving,
  ];
}

/// A bank or mobile money account being typed in and confirmed by the bank, as the iPhone's AccountEntry: the number
/// first, then the likeliest banks are asked at once and the one that knows it appears with the name on it.
final class AccountEntryCubit extends Cubit<AccountEntryState> {
  AccountEntryCubit(
    this._accounts, {
    PayoutCountry country = PayoutCountry.ng,
    SendMethod? method,
    this.pause = const Duration(milliseconds: 700),
    this.grace = const Duration(milliseconds: 500),
    this.patience = const Duration(seconds: 8),
  }) : super(AccountEntryState(country: country, method: method ?? SendMethod.methodsFor(country).first));

  final PayoutAccountsRepository _accounts;

  /// A number that can be shorter than the longest is checked after this pause in typing.
  final Duration pause;

  /// How long a likelier bank gets to answer after another one has: a phone number can be an account at both OPay
  /// and PalmPay.
  final Duration grace;

  /// The longest a whole search can take.
  final Duration patience;

  /// Which check the screen is showing. A newer one takes over, and the older one's answer is dropped.
  int _check = 0;
  int _typing = 0;

  Future<void> load() async {
    final country = state.country;
    final listed = await _accounts.institutions(country);
    if (isClosed || country != state.country) return;
    listed.fold((_) {}, (list) {
      if (list.isEmpty) return;
      emit(state.copyWith(institutions: list));
      _pickFirstProvider();
    });
  }

  Future<void> chooseCountry(PayoutCountry country) async {
    if (country == state.country) return;
    _stop();
    emit(AccountEntryState(country: country, method: SendMethod.methodsFor(country).first));
    await load();
  }

  void chooseMethod(SendMethod method) {
    if (method == state.method) return;
    _stop();
    emit(
      state.copyWith(
        method: method,
        number: '',
        verified: () => null,
        isVerifying: false,
        asking: const [],
        ruledOut: const {},
        error: () => null,
      ),
    );
    _pickFirstProvider();
  }

  /// The number as typed or pasted: digits only, never longer than the country's longest.
  Future<void> numberChanged(String typed) async {
    final digits = typed.replaceAll(RegExp(r'\D'), '');
    final number = digits.length > state.maxLength ? digits.substring(0, state.maxLength) : digits;
    if (number == state.number) return;
    _stop();
    final mine = ++_typing;
    emit(
      state.copyWith(
        number: number,
        verified: () => null,
        isVerifying: false,
        asking: const [],
        ruledOut: const {},
        error: () => null,
      ),
    );
    if (!state.isComplete) return;
    if (!state.checksOnLastDigit) {
      await Future<void>.delayed(pause);
      if (isClosed || mine != _typing) return;
    }
    if (!AccountGuess.isConfident(state.number, country: state.country, method: state.method)) return;
    await detect(state.guesses.take(AccountGuess.tries).toList());
  }

  /// The person tapped a bank: it is checked at once, taking over from a search still going.
  Future<void> pickInstitution(Institution institution) async {
    if (institution != state.institution) emit(state.copyWith(institution: () => institution, verified: () => null));
    await verify();
  }

  /// Picked in the full list: checked once the list closes, if the number is in.
  void chooseFromList(Institution institution) {
    if (institution != state.institution) emit(state.copyWith(institution: () => institution, verified: () => null));
  }

  /// Lets go of the check on screen, so a new number or a bank the person picks is never held up by a slow one.
  void stopChecking() {
    _stop();
    if (state.isVerifying || state.asking.isNotEmpty) emit(state.copyWith(isVerifying: false, asking: const []));
  }

  void _stop() => _check++;

  int _start(List<Institution> banks) {
    final mine = ++_check;
    emit(state.copyWith(isVerifying: true, error: () => null, asking: banks));
    return mine;
  }

  /// Asks the likeliest banks at once and shows the first that knows the account, without waiting for the others.
  /// With no match the person picks the bank.
  Future<void> detect(List<Institution> candidates) async {
    final number = state.number;
    if (!state.isComplete || state.verified != null || state.isVerifying || candidates.isEmpty) return;
    final mine = _start(candidates);
    final country = state.country;
    final result = await _search(candidates.length, (rank) async {
      final answer = await _accounts.verify(country, bankCode: candidates[rank].code, number: number);
      return answer.fold(
        (failure) => failure is ServerFailure && failure.status < 500 ? const _Answer.unknown() : const _Answer.none(),
        _Answer.knows,
      );
    });
    if (isClosed || mine != _check) return;
    final match = result.match;
    if (match == null) {
      final unknown = {for (final rank in result.unknown) candidates[rank]};
      emit(
        state.copyWith(
          isVerifying: false,
          asking: const [],
          ruledOut: {...state.ruledOut, ...unknown},
          error: () =>
              result.unknown.length < candidates.length ? "We couldn't find it on our own. Tap the bank." : null,
        ),
      );
      return;
    }
    final (rank, account) = match;
    final bank = candidates[rank];
    emit(
      state.copyWith(
        isVerifying: false,
        asking: const [],
        institution: () => bank,
        verified: () => account.withLogo(bank.logoKey),
      ),
    );
  }

  /// Checks with the bank the person picked, taking over from a search that is still going.
  Future<void> verify() async {
    final bank = state.institution;
    if (bank == null || !state.isComplete || state.verified != null) return;
    if (state.isVerifying && state.asking.length == 1 && state.asking.first == bank) return;
    final mine = _start([bank]);
    final result = await _accounts.verify(state.country, bankCode: bank.code, number: state.number);
    if (isClosed || mine != _check) return;
    result.fold(
      (failure) => emit(
        state.copyWith(
          isVerifying: false,
          asking: const [],
          error: () =>
              failure is ServerFailure ? failure.message : "We couldn't confirm this account with ${bank.name}.",
        ),
      ),
      (account) =>
          emit(state.copyWith(isVerifying: false, asking: const [], verified: () => account.withLogo(bank.logoKey))),
    );
  }

  /// Keeps the confirmed account on the server, where cash-outs find it by id.
  Future<SavedBank?> save() async {
    final verified = state.verified;
    if (verified == null || state.isSaving) return null;
    emit(state.copyWith(isSaving: true));
    final saved = await _accounts.save(state.country, verified);
    if (isClosed) return null;
    return saved.fold(
      (failure) {
        emit(state.copyWith(isSaving: false, error: () => failure.message));
        return null;
      },
      (bank) {
        emit(state.copyWith(isSaving: false));
        return SavedBank(
          recipientId: bank.recipientId,
          accountName: bank.accountName,
          bankCode: bank.bankCode,
          bankName: bank.bankName,
          last4: bank.last4,
          logoKey: bank.logoKey ?? verified.logoKey,
          isOwn: bank.isOwn,
          country: state.country.code,
        );
      },
    );
  }

  void _pickFirstProvider() {
    final providers = state.providers;
    if (providers.isEmpty || providers.contains(state.institution)) return;
    emit(state.copyWith(institution: () => providers.first));
  }

  /// Asks several banks about one number and stops as soon as it can.
  Future<_SearchResult> _search(int count, Future<_Answer> Function(int rank) ask) {
    final done = Completer<_SearchResult>();
    final result = _SearchResult();
    final waiting = {for (var rank = 0; rank < count; rank++) rank};
    Timer? graceTimer;
    final patienceTimer = Timer(patience, () {
      if (!done.isCompleted) done.complete(result);
    });
    void finish() {
      if (done.isCompleted) return;
      graceTimer?.cancel();
      patienceTimer.cancel();
      done.complete(result);
    }

    for (var rank = 0; rank < count; rank++) {
      unawaited(
        ask(rank).then((answer) {
          if (done.isCompleted) return;
          waiting.remove(rank);
          switch (answer) {
            case _Answer(:final account?):
              if (result.match == null) graceTimer = Timer(grace, finish);
              if (rank < (result.match?.$1 ?? count)) result.match = (rank, account);
            case _Answer(isUnknown: true):
              result.unknown.add(rank);
            case _:
              break;
          }
          if (waiting.isEmpty) return finish();
          final best = result.match?.$1;
          if (best != null && !waiting.any((left) => left < best)) finish();
        }),
      );
    }
    return done.future;
  }

  @override
  Future<void> close() {
    _check++;
    _typing++;
    return super.close();
  }
}

final class _Answer {
  const _Answer.knows(VerifiedAccount this.account) : isUnknown = false;
  const _Answer.unknown() : account = null, isUnknown = true;
  const _Answer.none() : account = null, isUnknown = false;

  final VerifiedAccount? account;
  final bool isUnknown;
}

final class _SearchResult {
  (int, VerifiedAccount)? match;
  final List<int> unknown = [];
}
