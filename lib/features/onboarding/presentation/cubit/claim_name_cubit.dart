import 'dart:async';
import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../auth/domain/entities/user.dart';
import '../../domain/entities/fliq_name.dart';
import '../../domain/entities/name_claim.dart';
import '../../domain/repositories/names_repository.dart';

enum NameStatus { empty, invalid, checking, available, taken, unreachable }

enum ClaimStep { name, profile }

final class ClaimNameState extends Equatable {
  const ClaimNameState({
    this.step = ClaimStep.name,
    this.text = '',
    this.status = NameStatus.empty,
    this.isWorking = false,
    this.claimed,
    this.displayName = '',
    this.finished,
  });

  final ClaimStep step;
  final String text;
  final NameStatus status;
  final bool isWorking;
  final User? claimed;
  final String displayName;
  final User? finished;

  FliqName? get name => FliqName.parse(text);

  bool get canClaim => status == NameStatus.available && name != null && !isWorking;

  ClaimNameState copyWith({
    ClaimStep? step,
    String? text,
    NameStatus? status,
    bool? isWorking,
    User? claimed,
    String? displayName,
    User? finished,
  }) => ClaimNameState(
    step: step ?? this.step,
    text: text ?? this.text,
    status: status ?? this.status,
    isWorking: isWorking ?? this.isWorking,
    claimed: claimed ?? this.claimed,
    displayName: displayName ?? this.displayName,
    finished: finished ?? this.finished,
  );

  @override
  List<Object?> get props => [step, text, status, isWorking, claimed, displayName, finished];
}

final class ClaimNameCubit extends Cubit<ClaimNameState> {
  ClaimNameCubit(
    this._names, {
    this.checkDelay = const Duration(milliseconds: 400),
    this.pendingDelay = const Duration(seconds: 2),
    this.pendingTries = 30,
  }) : super(const ClaimNameState());

  final NamesRepository _names;
  final Duration checkDelay;
  final Duration pendingDelay;
  final int pendingTries;
  Timer? _check;
  String? _idempotencyKey;
  FliqName? _keyFor;

  void textChanged(String text) {
    final cleaned = text.trim().toLowerCase().replaceFirst('@', '');
    _check?.cancel();
    if (cleaned.isEmpty) return emit(state.copyWith(text: cleaned, status: NameStatus.empty));
    final name = FliqName.parse(cleaned);
    if (name == null) return emit(state.copyWith(text: cleaned, status: NameStatus.invalid));
    emit(state.copyWith(text: cleaned, status: NameStatus.checking));
    _check = Timer(checkDelay, () => check(name));
  }

  Future<void> check(FliqName name) async {
    final free = await _names.isAvailable(name);
    if (isClosed || state.name != name) return;
    free.fold(
      (_) => emit(state.copyWith(status: NameStatus.unreachable)),
      (free) => emit(state.copyWith(status: free ? NameStatus.available : NameStatus.taken)),
    );
  }

  Future<void> claim() async {
    final name = state.name;
    if (!state.canClaim || name == null) return;
    if (_keyFor != name) {
      _keyFor = name;
      _idempotencyKey = _newKey();
    }
    emit(state.copyWith(isWorking: true));
    for (var attempt = 0; attempt < pendingTries; attempt++) {
      final result = await _names.claim(name, idempotencyKey: _idempotencyKey!);
      if (isClosed) return;
      switch (result) {
        case Ok(value: NameClaimed(:final user)):
          return emit(state.copyWith(isWorking: false, claimed: user, step: ClaimStep.profile));
        case Ok(value: NameClaimPending()):
          await Future<void>.delayed(pendingDelay);
        case Err(failure: ServerFailure(status: 409)):
          return emit(state.copyWith(isWorking: false, status: NameStatus.taken));
        case Err():
          return emit(state.copyWith(isWorking: false, status: NameStatus.unreachable));
      }
    }
    emit(state.copyWith(isWorking: false, status: NameStatus.unreachable));
  }

  void displayNameChanged(String value) => emit(state.copyWith(displayName: value));

  Future<void> finish() async {
    final claimed = state.claimed;
    if (claimed == null || state.isWorking) return;
    final displayName = state.displayName.trim();
    if (displayName.isEmpty) return emit(state.copyWith(finished: claimed));
    emit(state.copyWith(isWorking: true));
    final saved = await _names.saveDisplayName(displayName);
    emit(state.copyWith(isWorking: false, finished: saved.fold((_) => claimed, (user) => user)));
  }

  void skip() {
    final claimed = state.claimed;
    if (claimed == null || state.isWorking) return;
    emit(state.copyWith(finished: claimed));
  }

  static String _newKey() {
    final random = Random.secure();
    return List.generate(16, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
  }

  @override
  Future<void> close() {
    _check?.cancel();
    return super.close();
  }
}
