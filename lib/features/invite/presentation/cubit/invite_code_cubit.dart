import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/referral.dart';
import '../../domain/repositories/referral_repository.dart';

enum InviteCodeStatus { empty, invalid, checking, found, unknown, unreachable, saved }

final class InviteCodeState extends Equatable {
  const InviteCodeState({
    this.text = '',
    this.status = InviteCodeStatus.empty,
    this.inviter,
    this.isSaving = false,
    this.problem,
  });

  final String text;
  final InviteCodeStatus status;
  final ReferralPerson? inviter;
  final bool isSaving;
  final String? problem;

  InviteLink? get link => InviteLink.typed(text);
  bool get canSave => status == InviteCodeStatus.found && !isSaving;

  InviteCodeState copyWith({
    String? text,
    InviteCodeStatus? status,
    ReferralPerson? inviter,
    bool clearInviter = false,
    bool? isSaving,
    String? problem,
    bool clearProblem = false,
  }) => InviteCodeState(
    text: text ?? this.text,
    status: status ?? this.status,
    inviter: clearInviter ? null : inviter ?? this.inviter,
    isSaving: isSaving ?? this.isSaving,
    problem: clearProblem ? null : problem ?? this.problem,
  );

  @override
  List<Object?> get props => [text, status, inviter, isSaving, problem];
}

/// Entering a friend's code: a name or a whole link, looked up as it is typed, then saved to the account.
final class InviteCodeCubit extends Cubit<InviteCodeState> {
  InviteCodeCubit(this._referrals, {InviteLink? prefilled, this.checkDelay = const Duration(milliseconds: 350)})
    : super(const InviteCodeState()) {
    if (prefilled != null) textChanged(prefilled.code);
  }

  final ReferralRepository _referrals;
  final Duration checkDelay;
  Timer? _check;

  void textChanged(String text) {
    if (text == state.text && state.status != InviteCodeStatus.empty) return;
    _check?.cancel();
    final link = InviteLink.typed(text);
    if (text.trim().isEmpty) {
      return emit(InviteCodeState(text: text));
    }
    if (link == null) {
      return emit(InviteCodeState(text: text, status: InviteCodeStatus.invalid));
    }
    emit(InviteCodeState(text: text, status: InviteCodeStatus.checking));
    _check = Timer(checkDelay, () => unawaited(resolve(link)));
  }

  /// Runs the lookup now. The screen debounces through [textChanged]; tests call this.
  Future<void> resolve(InviteLink link) async {
    final result = await _referrals.lookup(link.code);
    if (isClosed || state.link != link) return;
    switch (result) {
      case Ok(:final value):
        emit(state.copyWith(status: InviteCodeStatus.found, inviter: value.inviter));
      case Err(failure: ServerFailure(status: 404)):
        emit(state.copyWith(status: InviteCodeStatus.unknown, clearInviter: true));
      case Err():
        emit(state.copyWith(status: InviteCodeStatus.unreachable, clearInviter: true));
    }
  }

  /// Saves the inviter. False when the server said no, with the reason in `problem`.
  Future<bool> save() async {
    final link = state.link;
    if (!state.canSave || link == null) return false;
    emit(state.copyWith(isSaving: true, clearProblem: true));
    final result = await _referrals.setInviter(link.code);
    if (isClosed) return false;
    switch (result) {
      case Ok(:final value):
        emit(state.copyWith(isSaving: false, status: InviteCodeStatus.saved, inviter: value.inviter));
        return true;
      case Err(failure: ServerFailure(:final message)):
        emit(state.copyWith(isSaving: false, problem: message));
      case Err():
        emit(
          state.copyWith(
            isSaving: false,
            problem: "We couldn't save that just now. You can add it later from Invite friends.",
          ),
        );
    }
    return false;
  }

  @override
  Future<void> close() {
    _check?.cancel();
    return super.close();
  }
}
