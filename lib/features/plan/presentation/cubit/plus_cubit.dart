import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../../core/passkey/passkey_stamper.dart';
import '../../../../core/passkey/send_signer.dart';
import '../../../identity/domain/entities/identity_words.dart';
import '../../../pay/domain/entities/dollar_send.dart';
import '../../domain/repositories/plan_repository.dart';

/// The Plus sheet: the pitch, the payment drafting, the send confirm, the passkey, then the welcome.
enum PlusStage { pitch, drafting, confirming, approving, joined }

final class PlusState extends Equatable {
  const PlusState({this.stage = PlusStage.pitch, this.draft, this.problem});

  final PlusStage stage;
  final DollarSendDraft? draft;
  final String? problem;

  bool get isWorking => stage == PlusStage.drafting || stage == PlusStage.approving;

  PlusState copyWith({PlusStage? stage, DollarSendDraft? draft, String? problem}) =>
      PlusState(stage: stage ?? this.stage, draft: draft ?? this.draft, problem: problem);

  @override
  List<Object?> get props => [stage, draft, problem];
}

final class PlusCubit extends Cubit<PlusState> {
  PlusCubit({required this._plans, required this._signer, required this.onJoined}) : super(const PlusState());

  final PlanRepository _plans;
  final SendSigner _signer;

  /// The payment landed: the plan is read again so the whole app knows.
  final Future<void> Function() onJoined;

  Future<void> buy() async {
    if (state.stage != PlusStage.pitch) return;
    emit(state.copyWith(stage: PlusStage.drafting));
    final purchase = await _plans.buyPlus();
    if (isClosed) return;
    purchase.fold(
      (failure) => emit(PlusState(problem: _words(failure))),
      (purchase) => emit(PlusState(stage: PlusStage.confirming, draft: purchase.draft)),
    );
  }

  /// Back from the confirm to the pitch, with no draft kept.
  void back() {
    if (state.stage == PlusStage.confirming) emit(const PlusState());
  }

  Future<void> approve() async {
    final draft = state.draft;
    if (draft == null || state.stage != PlusStage.confirming) return;
    emit(state.copyWith(stage: PlusStage.approving));
    final Result<DollarSendState> outcome;
    try {
      outcome = await _signer.approve(draft.approval, (proof) => _plans.approve(draft.sendId, proof));
    } on PasskeyCancelled {
      return emit(state.copyWith(stage: PlusStage.confirming, problem: 'Nothing was paid.'));
    } on Exception {
      return emit(
        state.copyWith(stage: PlusStage.confirming, problem: "Your passkey couldn't approve this. Try again."),
      );
    }
    if (isClosed) return;
    switch (outcome) {
      case Err(:final failure):
        emit(state.copyWith(stage: PlusStage.confirming, problem: _words(failure)));
      case Ok(value: DollarSendState.failed):
        emit(state.copyWith(stage: PlusStage.confirming, problem: "That payment didn't go through. Nothing was paid."));
      case Ok():
        emit(state.copyWith(stage: PlusStage.joined));
        await onJoined();
    }
  }

  static String _words(Failure failure) => IdentityWords.message(failure);
}
