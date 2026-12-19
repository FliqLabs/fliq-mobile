import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../lock/domain/services/biometrics.dart';
import '../../../pay/domain/entities/dollar_amount.dart';
import '../../domain/entities/limits.dart';
import '../../domain/repositories/limits_repository.dart';

final class DailyLimitState extends Equatable {
  const DailyLimitState({this.limits, this.loaded = false, this.amount = '', this.isWorking = false, this.message});

  final Limits? limits;
  final bool loaded;

  /// What is typed in the editor, as decimal text.
  final String amount;
  final bool isWorking;
  final String? message;

  int? get typedCents => amount.isEmpty ? null : DollarAmount.cents(amount);

  bool get canSave => !isWorking && typedCents != null && typedCents != limits?.limitCents;

  /// Saving the typed amount waits a day: it is higher than the limit in force.
  bool get typedIsRaise => typedCents != null && (limits?.isRaise(typedCents!) ?? false);

  DailyLimitState copyWith({Limits? limits, bool? loaded, String? amount, bool? isWorking, String? message}) =>
      DailyLimitState(
        limits: limits ?? this.limits,
        loaded: loaded ?? this.loaded,
        amount: amount ?? this.amount,
        isWorking: isWorking ?? this.isWorking,
        message: message,
      );

  @override
  List<Object?> get props => [limits, loaded, amount, isWorking, message];
}

/// The most that can leave the account in a day. Every change asks for the phone's fingerprint or screen lock first,
/// as the iPhone asks for Face ID.
final class DailyLimitCubit extends Cubit<DailyLimitState> {
  DailyLimitCubit({required this._limits, required this._biometrics}) : super(const DailyLimitState());

  final LimitsRepository _limits;
  final Biometrics _biometrics;

  static const couldNotLoad = "We couldn't load your limit. Pull down to try again.";
  static const didNotSave = "That didn't save. Check your connection and try again.";

  Future<void> load() async {
    final limits = await _limits.limits();
    if (isClosed) return;
    limits.fold(
      (_) => emit(state.copyWith(loaded: true, message: state.limits == null ? couldNotLoad : null)),
      (limits) => emit(state.copyWith(limits: limits, loaded: true)),
    );
  }

  void startEditing() => emit(state.copyWith(amount: ''));

  void amountChanged(String text) => emit(state.copyWith(amount: DollarAmount.typed(text, previous: state.amount)));

  /// Saves the typed limit. True when the editor can close.
  Future<bool> save() async {
    final cents = state.typedCents;
    if (cents == null || !state.canSave) return false;
    return _change('Change your daily limit', () => _limits.setDailyLimit(cents));
  }

  Future<bool> remove() => _change('Remove your daily limit', () => _limits.setDailyLimit(null));

  Future<bool> cancelPending() => _change('Cancel the change to your daily limit', _limits.cancelPending);

  Future<bool> _change(String reason, Future<Result<Limits>> Function() work) async {
    if (state.isWorking) return false;
    if (!await _biometrics.authenticate(reason, allowDeviceCredential: true)) return false;
    emit(state.copyWith(isWorking: true));
    final changed = await work();
    if (isClosed) return false;
    return changed.fold(
      (failure) {
        emit(state.copyWith(isWorking: false, message: failure is ServerFailure ? failure.message : didNotSave));
        return false;
      },
      (limits) {
        emit(state.copyWith(limits: limits, isWorking: false));
        return true;
      },
    );
  }
}
