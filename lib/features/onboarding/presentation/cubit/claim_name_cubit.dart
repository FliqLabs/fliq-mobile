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

enum ClaimStep { name, invite, profile, ownAccount }

final class ClaimNameState extends Equatable {
  const ClaimNameState({
    this.step = ClaimStep.name,
    this.text = '',
    this.status = NameStatus.empty,
    this.suggestions = const [],
    this.isWorking = false,
    this.claimed,
    this.displayName = '',
    this.occupation = '',
    this.finished,
  });

  final ClaimStep step;
  final String text;
  final NameStatus status;
  final List<String> suggestions;
  final bool isWorking;
  final User? claimed;
  final String displayName;
  final String occupation;
  final User? finished;

  FliqName? get name => FliqName.parse(text);

  bool get canClaim => status == NameStatus.available && name != null && !isWorking;

  String? get claimedHandle => claimed?.fliqName?.split('.').first ?? name?.value;

  ClaimNameState copyWith({
    ClaimStep? step,
    String? text,
    NameStatus? status,
    List<String>? suggestions,
    bool? isWorking,
    User? claimed,
    String? displayName,
    String? occupation,
    User? finished,
  }) => ClaimNameState(
    step: step ?? this.step,
    text: text ?? this.text,
    status: status ?? this.status,
    suggestions: suggestions ?? this.suggestions,
    isWorking: isWorking ?? this.isWorking,
    claimed: claimed ?? this.claimed,
    displayName: displayName ?? this.displayName,
    occupation: occupation ?? this.occupation,
    finished: finished ?? this.finished,
  );

  @override
  List<Object?> get props => [step, text, status, suggestions, isWorking, claimed, displayName, occupation, finished];
}

final class ClaimNameCubit extends Cubit<ClaimNameState> {
  ClaimNameCubit(
    this._names, {
    this.checkDelay = const Duration(milliseconds: 300),
    this.pendingDelay = const Duration(seconds: 2),
    this.pendingTries = 30,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       super(const ClaimNameState());

  final NamesRepository _names;
  final Duration checkDelay;
  final Duration pendingDelay;
  final int pendingTries;
  final DateTime Function() _now;
  Timer? _check;
  String? _idempotencyKey;
  FliqName? _keyFor;

  void textChanged(String text) {
    final cleaned = text.trim().toLowerCase().replaceFirst('@', '');
    if (cleaned == state.text) return;
    _check?.cancel();
    if (cleaned.isEmpty) return emit(state.copyWith(text: cleaned, status: NameStatus.empty, suggestions: const []));
    final name = FliqName.parse(cleaned);
    if (name == null) {
      return emit(state.copyWith(text: cleaned, status: NameStatus.invalid, suggestions: const []));
    }
    emit(state.copyWith(text: cleaned, status: NameStatus.checking, suggestions: const []));
    _check = Timer(checkDelay, () => check(name));
  }

  void pick(String suggestion) {
    if (state.isWorking) return;
    textChanged(suggestion);
  }

  Future<void> check(FliqName name) async {
    final free = await _names.isAvailable(name);
    if (isClosed || state.name != name) return;
    switch (free) {
      case Err():
        emit(state.copyWith(status: NameStatus.unreachable));
      case Ok(value: true):
        emit(state.copyWith(status: NameStatus.available));
      case Ok(value: false):
        emit(state.copyWith(status: NameStatus.taken));
        await _suggest(name);
    }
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
          return emit(state.copyWith(isWorking: false, claimed: user, step: ClaimStep.invite));
        case Ok(value: NameClaimPending()):
          await Future<void>.delayed(pendingDelay);
        case Err(failure: ServerFailure(status: 409)):
          emit(state.copyWith(isWorking: false, status: NameStatus.taken));
          return _suggest(name);
        case Err():
          return emit(state.copyWith(isWorking: false, status: NameStatus.unreachable));
      }
    }
    emit(state.copyWith(isWorking: false, status: NameStatus.unreachable));
  }

  void displayNameChanged(String value) => emit(state.copyWith(displayName: value));

  void occupationChanged(String value) => emit(state.copyWith(occupation: value));

  void toProfile() {
    if (state.claimed == null) return;
    emit(state.copyWith(step: ClaimStep.profile));
  }

  void toOwnAccount() {
    if (state.claimed == null) return;
    emit(state.copyWith(step: ClaimStep.ownAccount));
  }

  Future<void> finish() async {
    final claimed = state.claimed;
    if (claimed == null || state.isWorking) return;
    final displayName = state.displayName.trim();
    final occupation = state.occupation.trim();
    if (displayName.isEmpty && occupation.isEmpty) return emit(state.copyWith(finished: claimed));
    emit(state.copyWith(isWorking: true));
    final saved = await _names.saveProfile(
      displayName: displayName.isEmpty ? null : displayName,
      occupation: occupation.isEmpty ? null : occupation,
    );
    if (isClosed) return;
    emit(state.copyWith(isWorking: false, finished: saved.fold((_) => claimed, (user) => user)));
  }

  Future<void> _suggest(FliqName name) async {
    final first = state.displayName.trim().split(' ').first.toLowerCase();
    final initial = first.isEmpty ? '' : first[0];
    final year = (_now().year % 100).toString().padLeft(2, '0');
    final options = [
      '${name.value}-$initial',
      '${name.value}$year',
      '${name.value}-pay',
      'hey-${name.value}',
    ].map(FliqName.parse).whereType<FliqName>().where((option) => option != name).toList();
    final answers = await Future.wait(options.map(_names.isAvailable));
    if (isClosed || state.name != name || state.status != NameStatus.taken) return;
    final free = [
      for (final (index, answer) in answers.indexed)
        if (answer case Ok(value: true)) options[index].value,
    ];
    emit(state.copyWith(suggestions: free.take(3).toList()));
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
