import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../../core/passkey/passkey_stamper.dart';
import '../../../../core/passkey/send_signer.dart';
import '../../../home/domain/repositories/balance_repository.dart';
import '../../../identity/domain/entities/identity_words.dart';
import '../../domain/entities/dollar_amount.dart';
import '../../domain/entities/dollar_send.dart';
import '../../domain/entities/payee.dart';
import '../../domain/repositories/dollar_send_repository.dart';

enum PayStage { entering, drafting, reviewing, approving, finished }

final class PayState extends Equatable {
  const PayState({
    required this.payee,
    this.amount = '',
    this.availableCents,
    this.stage = PayStage.entering,
    this.draft,
    this.outcome,
    this.error,
  });

  final Payee payee;
  final String amount;
  final int? availableCents;
  final PayStage stage;
  final DollarSendDraft? draft;
  final DollarSendState? outcome;
  final String? error;

  int get cents => DollarAmount.cents(amount);

  bool get isOverBalance => availableCents != null && cents > availableCents!;

  bool get canReview => cents > 0 && !isOverBalance && stage == PayStage.entering;

  /// True while a chat send is between the tap and the answer, as the iPhone's PersonPayFlow.isSending.
  bool get isSending => stage == PayStage.drafting || stage == PayStage.approving;

  PayState copyWith({
    String? amount,
    int? availableCents,
    PayStage? stage,
    DollarSendDraft? draft,
    DollarSendState? outcome,
    String? error,
  }) => PayState(
    payee: payee,
    amount: amount ?? this.amount,
    availableCents: availableCents ?? this.availableCents,
    stage: stage ?? this.stage,
    draft: draft ?? this.draft,
    outcome: outcome ?? this.outcome,
    error: error,
  );

  @override
  List<Object?> get props => [payee, amount, availableCents, stage, draft, outcome, error];
}

final class PayCubit extends Cubit<PayState> {
  PayCubit({required Payee payee, required this._sends, required this._balances, required this._signer})
    : super(PayState(payee: payee));

  final DollarSendRepository _sends;
  final BalanceRepository _balances;
  final SendSigner _signer;

  Future<void> loadBalance() async {
    final balance = await _balances.balance();
    balance.fold((_) {}, (balance) => emit(state.copyWith(availableCents: DollarAmount.cents(balance.usd))));
  }

  void amountChanged(String text) => emit(state.copyWith(amount: DollarAmount.typed(text, previous: state.amount)));

  void pickAmount(int cents) => emit(state.copyWith(amount: DollarAmount.decimal(cents)));

  void editAmount() => emit(state.copyWith(stage: PayStage.entering));

  Future<void> review() async {
    if (!state.canReview) return;
    emit(state.copyWith(stage: PayStage.drafting));
    final draft = await _sends.draft(state.payee, DollarAmount.decimal(state.cents));
    draft.fold(
      (failure) => emit(state.copyWith(stage: PayStage.entering, error: IdentityWords.message(failure))),
      (draft) => emit(state.copyWith(stage: PayStage.reviewing, draft: draft)),
    );
  }

  /// Sends straight from the chat composer: draft, approve with the passkey, done. No review screen, as the iPhone's
  /// PersonPayFlow.pay(). True when the money left; the amount is then cleared for the next one.
  Future<bool> send() async {
    if (!state.canReview) return false;
    final cents = state.cents;
    emit(state.copyWith(stage: PayStage.drafting));
    final drafted = await _sends.draft(state.payee, DollarAmount.decimal(cents));
    final DollarSendDraft draft;
    switch (drafted) {
      case Ok(:final value):
        draft = value;
      case Err(:final failure):
        emit(state.copyWith(stage: PayStage.entering, error: _chatError(failure)));
        return false;
    }
    emit(state.copyWith(stage: PayStage.approving, draft: draft));
    final Result<DollarSendState> outcome;
    try {
      outcome = await _signer.approve(draft.approval, (proof) => _sends.approve(draft.sendId, proof));
    } on PasskeyCancelled {
      emit(state.copyWith(stage: PayStage.entering));
      return false;
    } on Exception {
      emit(state.copyWith(stage: PayStage.entering, error: _didntGo));
      return false;
    }
    switch (outcome) {
      case Ok(:final value) when value != DollarSendState.failed:
        final left = state.availableCents == null ? null : state.availableCents! - cents;
        emit(PayState(payee: state.payee, availableCents: left, outcome: value, draft: draft));
        return true;
      case Ok():
        emit(state.copyWith(stage: PayStage.entering, error: _didntGo));
        return false;
      case Err(:final failure):
        emit(state.copyWith(stage: PayStage.entering, error: _chatError(failure)));
        return false;
    }
  }

  static const _didntGo = "The payment didn't go through. Nothing moved.";

  static String _chatError(Failure failure) {
    if (IdentityWords.isNeeded(failure)) return IdentityWords.neededFirst;
    if (failure is ServerFailure && (failure.code == 'insufficient_balance' || failure.status == 402)) {
      return "Your balance doesn't have enough for this.";
    }
    if (failure is ServerFailure && failure.status >= 400 && failure.status < 500) return failure.message;
    return _didntGo;
  }

  Future<void> approve() async {
    final draft = state.draft;
    if (draft == null || state.stage != PayStage.reviewing) return;
    emit(state.copyWith(stage: PayStage.approving));
    final Result<DollarSendState> outcome;
    try {
      outcome = await _signer.approve(draft.approval, (proof) => _sends.approve(draft.sendId, proof));
    } on PasskeyCancelled {
      return emit(state.copyWith(stage: PayStage.reviewing, error: 'Nothing was sent.'));
    } on Exception {
      return emit(state.copyWith(stage: PayStage.reviewing, error: "Your passkey couldn't approve this. Try again."));
    }
    outcome.fold(
      (failure) => emit(state.copyWith(stage: PayStage.reviewing, error: IdentityWords.message(failure))),
      (outcome) => emit(state.copyWith(stage: PayStage.finished, outcome: outcome)),
    );
  }
}
