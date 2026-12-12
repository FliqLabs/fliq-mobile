import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../domain/entities/bank_top_up.dart';
import '../../domain/entities/kyc.dart';
import '../../domain/entities/naira_amount.dart';
import '../../domain/repositories/top_up_repository.dart';

enum AddMoneyStage { amount, identity, paying, finished }

final class AddMoneyState extends Equatable {
  const AddMoneyState({
    this.amount = '',
    this.stage = AddMoneyStage.amount,
    this.topUp,
    this.isBusy = false,
    this.error,
  });

  final String amount;
  final AddMoneyStage stage;
  final BankTopUp? topUp;
  final bool isBusy;
  final String? error;

  int? get naira => NairaAmount.read(amount);

  String? get amountProblem => NairaAmount.problem(naira);

  bool get canContinue => NairaAmount.isValid(naira) && stage == AddMoneyStage.amount && !isBusy;

  AddMoneyState copyWith({String? amount, AddMoneyStage? stage, BankTopUp? topUp, bool? isBusy, String? error}) =>
      AddMoneyState(
        amount: amount ?? this.amount,
        stage: stage ?? this.stage,
        topUp: topUp ?? this.topUp,
        isBusy: isBusy ?? this.isBusy,
        error: error,
      );

  @override
  List<Object?> get props => [amount, stage, topUp, isBusy, error];
}

final class AddMoneyCubit extends Cubit<AddMoneyState> {
  AddMoneyCubit(this._topUps, {this.pollEvery = const Duration(seconds: 5)}) : super(const AddMoneyState());

  final TopUpRepository _topUps;
  final Duration pollEvery;
  Timer? _poll;

  void amountChanged(String text) => emit(state.copyWith(amount: text.replaceAll(RegExp(r'[^\d]'), '')));

  void pickAmount(int naira) => amountChanged('$naira');

  void backToAmount() => emit(state.copyWith(stage: AddMoneyStage.amount));

  Future<void> start() async {
    if (!state.canContinue) return;
    await _create(null);
  }

  Future<void> submitIdentity(Kyc kyc) async {
    if (state.stage != AddMoneyStage.identity || state.isBusy || !kyc.isComplete) return;
    await _create(kyc);
  }

  Future<void> _create(Kyc? kyc) async {
    emit(state.copyWith(isBusy: true));
    final result = await _topUps.create(state.naira!, kyc: kyc);
    result.fold(_failed, (topUp) {
      emit(state.copyWith(stage: AddMoneyStage.paying, topUp: topUp, isBusy: false));
      _watch();
    });
  }

  void _failed(Failure failure) {
    final code = failure is ServerFailure ? failure.code : null;
    switch (code) {
      case 'kyc_required':
        emit(state.copyWith(stage: AddMoneyStage.identity, isBusy: false));
      default:
        emit(state.copyWith(isBusy: false, error: failure.message));
    }
  }

  void _watch() {
    _poll?.cancel();
    _poll = Timer.periodic(pollEvery, (_) => check());
  }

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
