import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../../core/passkey/passkey_ceremony.dart';
import '../../../../core/passkey/passkey_memory.dart';
import '../../../../core/passkey/passkey_stamper.dart';
import '../../../auth/domain/entities/passkey_challenge.dart';
import '../../../receive/domain/repositories/wallet_repository.dart';
import '../../domain/repositories/dollar_account_repository.dart';

/// Whether this account has its dollar account, as the server last said.
enum DollarAccount {
  /// Not asked yet, or the server could not be reached: Home opens as usual.
  unknown,

  /// The account has its dollar account.
  ready,

  /// The server says there is none: the gate opens over Home until it exists.
  needed,
}

/// The three things that happen while the account is set up, in order, as on the iPhone.
enum DollarAccountStep {
  approve(title: 'Approve with your passkey', working: 'Waiting for your passkey'),
  wallet(title: 'Create your dollar wallet', working: 'Creating your wallet'),
  switchOver(title: 'Switch fliq to it', working: 'Switching over');

  const DollarAccountStep({required this.title, required this.working});

  final String title;
  final String working;
}

enum SetUpStepState { waiting, working, done }

final class DollarAccountState extends Equatable {
  const DollarAccountState({this.account = DollarAccount.unknown, this.step, this.isDone = false, this.problem});

  final DollarAccount account;

  /// The step under way, or null while nothing is.
  final DollarAccountStep? step;
  final bool isDone;
  final String? problem;

  /// The gate stays over Home until the account exists and the switch over has been shown.
  bool get needsSetUp => account == DollarAccount.needed;

  bool get isWorking => step != null && !isDone;

  /// Done steps get a tick, the current one a spinner, the rest an empty circle.
  SetUpStepState stateOf(DollarAccountStep item) {
    if (isDone) return SetUpStepState.done;
    final step = this.step;
    if (step == null) return SetUpStepState.waiting;
    if (item.index < step.index) return SetUpStepState.done;
    return item == step ? SetUpStepState.working : SetUpStepState.waiting;
  }

  DollarAccountState copyWith({
    DollarAccount? account,
    DollarAccountStep? Function()? step,
    bool? isDone,
    String? Function()? problem,
  }) => DollarAccountState(
    account: account ?? this.account,
    step: step == null ? this.step : step(),
    isDone: isDone ?? this.isDone,
    problem: problem == null ? this.problem : problem(),
  );

  @override
  List<Object?> get props => [account, step, isDone, problem];
}

/// An account without a dollar account sets one up before it can use fliq. The API answers 404 on the dollar
/// wallet for an account that has none; anything else (offline, a server fault) leaves Home open rather than
/// locking the person out of their own app.
final class DollarAccountCubit extends Cubit<DollarAccountState> {
  DollarAccountCubit({
    required this._wallets,
    required this._accounts,
    required this._passkeys,
    required this._memory,
    this.settle = const Duration(milliseconds: 1600),
  }) : super(const DollarAccountState());

  final WalletRepository _wallets;
  final DollarAccountRepository _accounts;
  final PasskeyCeremony _passkeys;
  final PasskeyMemory _memory;

  /// How long "All set" shows before the gate closes.
  final Duration settle;

  /// Asks the server which account this is on. Run after sign-in and again once the account is made.
  Future<void> check() async {
    final result = await _wallets.wallet();
    if (isClosed) return;
    switch (result) {
      case Ok():
        emit(state.copyWith(account: DollarAccount.ready));
      case Err(failure: ServerFailure(status: 404)):
        emit(state.copyWith(account: DollarAccount.needed));
      case Err():
        // Offline or a server fault: what the server last said stands.
        break;
    }
  }

  /// Signing out: the next account is asked afresh.
  void reset() => emit(const DollarAccountState());

  /// The passkey, the account, then the switch over, as the iPhone's `MoveDollarsModel.run`.
  Future<void> setUp() async {
    if (state.isWorking || state.isDone) return;
    emit(state.copyWith(problem: () => null, step: () => DollarAccountStep.approve));
    final options = await _accounts.options();
    if (isClosed) return;
    final PasskeyChallenge challenge;
    switch (options) {
      case Ok(:final value):
        challenge = value;
      case Err(:final failure):
        return _fail(failure.message);
    }
    final PasskeyResult made;
    try {
      made = await _passkeys.register(challenge.options);
    } on PasskeyCancelled {
      if (!isClosed) emit(state.copyWith(step: () => null));
      return;
    } on Exception {
      return _fail("We couldn't set up your account just now. Try again.");
    }
    if (isClosed) return;
    await _memory.remember(made.credentialId);
    emit(state.copyWith(step: () => DollarAccountStep.wallet));
    final created = await _accounts.create(challenge.challengeId, made.credential);
    if (isClosed) return;
    switch (created) {
      case Ok():
        break;
      // Made already, from another phone or an earlier try: just switch over.
      case Err(failure: ServerFailure(status: 409)):
        break;
      case Err(:final failure):
        return _fail(failure.message);
    }
    emit(state.copyWith(step: () => DollarAccountStep.switchOver));
    final wallet = await _wallets.wallet();
    if (isClosed) return;
    if (wallet case Err(:final failure) when failure is! ServerFailure || failure.status == 404) {
      return _fail(failure.message);
    }
    emit(state.copyWith(isDone: true));
    await Future<void>.delayed(settle);
    if (!isClosed) emit(state.copyWith(account: DollarAccount.ready));
  }

  void _fail(String message) {
    if (!isClosed) emit(state.copyWith(step: () => null, problem: () => message));
  }
}
