import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../../core/format/money.dart';
import '../../../../core/network/idempotency_key.dart';
import '../../../../core/passkey/approval.dart';
import '../../../../core/passkey/passkey_stamper.dart';
import '../../../../core/passkey/send_signer.dart';
import '../../../home/domain/repositories/balance_repository.dart';
import '../../../pay/domain/entities/dollar_amount.dart';
import '../../../pay/domain/entities/dollar_send.dart';
import '../../domain/entities/earn_overview.dart';
import '../../domain/repositories/earn_repository.dart';

enum EarnMoveStage { amount, moving, done, failed }

/// What a move screen opens with: the lender, which way, the lenders to pick from and what can move.
final class EarnMoveRequest extends Equatable {
  const EarnMoveRequest({required this.product, required this.direction, this.choices = const [], this.availableCents});

  final EarnProduct product;
  final EarnDirection direction;
  final List<EarnProduct> choices;
  final int? availableCents;

  @override
  List<Object?> get props => [product, direction, choices, availableCents];
}

final class EarnMoveState extends Equatable {
  const EarnMoveState({
    required this.product,
    required this.direction,
    this.choices = const [],
    this.amount = '',
    this.availableCents,
    this.stage = EarnMoveStage.amount,
    this.problem,
    this.isWorking = false,
    this.approved = false,
    this.isSlow = false,
    this.everything = false,
    this.movedCents,
  });

  final EarnProduct product;
  final EarnDirection direction;

  /// The lenders on show to pick from.
  final List<EarnProduct> choices;

  /// What was typed: dollars with up to two places.
  final String amount;

  /// Dollars free to put in, or what is in the lender to take out.
  final int? availableCents;
  final EarnMoveStage stage;
  final String? problem;
  final bool isWorking;

  /// The fingerprint or passkey said yes: from here a lost answer may hide a move that went through.
  final bool approved;

  /// Twenty seconds in, the screen says so and can be closed.
  final bool isSlow;

  /// Set by "Use all" when taking out: everything comes out, interest to the last fraction of a cent.
  final bool everything;
  final int? movedCents;

  bool get isIn => direction == EarnDirection.into;
  int get cents => DollarAmount.cents(amount);
  bool get hasAmount => cents > 0;
  bool get isOverAvailable => availableCents != null && cents > availableCents!;
  bool get canMove => hasAmount && !isOverAvailable && !isWorking;

  /// About what this earns in a year at the picked lender's rate, in cents.
  int get yearlyCents => EarnRate.yearlyCents(cents, product.rate);

  EarnMoveState copyWith({
    EarnProduct? product,
    String? amount,
    int? Function()? availableCents,
    EarnMoveStage? stage,
    String? Function()? problem,
    bool? isWorking,
    bool? approved,
    bool? isSlow,
    bool? everything,
    int? movedCents,
  }) => EarnMoveState(
    product: product ?? this.product,
    direction: direction,
    choices: choices,
    amount: amount ?? this.amount,
    availableCents: availableCents == null ? this.availableCents : availableCents(),
    stage: stage ?? this.stage,
    problem: problem == null ? this.problem : problem(),
    isWorking: isWorking ?? this.isWorking,
    approved: approved ?? this.approved,
    isSlow: isSlow ?? this.isSlow,
    everything: everything ?? this.everything,
    movedCents: movedCents ?? this.movedCents,
  );

  @override
  List<Object?> get props => [
    product,
    direction,
    choices,
    amount,
    availableCents,
    stage,
    problem,
    isWorking,
    approved,
    isSlow,
    everything,
    movedCents,
  ];
}

/// One move into or out of a lender: the amount, the fingerprint, then following it until it lands.
final class EarnMoveCubit extends Cubit<EarnMoveState> {
  EarnMoveCubit({
    required EarnProduct product,
    required EarnDirection direction,
    List<EarnProduct> choices = const [],
    int? availableCents,
    required this._earn,
    required this._balances,
    required this._signer,
    this.pollInterval = const Duration(milliseconds: 500),
    String Function()? newKey,
  }) : _newKey = newKey ?? newIdempotencyKey,
       super(
         EarnMoveState(
           product: product,
           direction: direction,
           choices: choices,
           availableCents: direction == EarnDirection.out ? product.balanceCents : availableCents,
         ),
       );

  static const pollAttempts = 200;

  /// After this many looks (20 seconds at the usual pace) the screen says it is slow and can be closed.
  static const slowAfter = 40;

  static const lostConnection = 'We lost the connection. Check your balance before trying again.';
  static const nothingMoved = "That didn't go through. Nothing moved. Try again.";
  static const expired = 'send_expired';

  final EarnRepository _earn;
  final BalanceRepository _balances;
  final SendSigner _signer;
  final Duration pollInterval;
  final String Function() _newKey;

  /// Fresh figures for what can move: the balance to put in, or what the lender holds now.
  Future<void> loadAvailable() async {
    if (state.isIn) {
      final balance = await _balances.balance();
      if (isClosed) return;
      if (balance case Ok(:final value)) emit(state.copyWith(availableCents: () => Money.wholeCents(value.usd)));
      return;
    }
    final overview = await _earn.overview();
    if (isClosed) return;
    if (overview case Ok(:final value)) {
      for (final product in value.products) {
        if (product.id == state.product.id) emit(state.copyWith(availableCents: () => product.balanceCents));
      }
    }
  }

  /// Switches lender before moving. Taking out, what is available is what that lender holds.
  void choose(EarnProduct next) {
    if (next.id == state.product.id || state.isWorking) return;
    emit(
      state.copyWith(
        product: next,
        problem: () => null,
        availableCents: state.isIn ? null : () => next.balanceCents,
        everything: state.isIn ? null : false,
      ),
    );
  }

  void type(String key) {
    if (state.isWorking) return;
    final next = DollarAmount.typed('${state.amount}$key', previous: state.amount);
    emit(state.copyWith(amount: next, everything: false, problem: () => null));
  }

  void delete() {
    if (state.isWorking || state.amount.isEmpty) return;
    emit(
      state.copyWith(
        amount: state.amount.substring(0, state.amount.length - 1),
        everything: false,
        problem: () => null,
      ),
    );
  }

  void clear() {
    if (state.isWorking) return;
    emit(state.copyWith(amount: '', everything: false, problem: () => null));
  }

  /// Shown to the cent; taking out, "all" also takes the fractions.
  void useAll() {
    final available = state.availableCents;
    if (available == null || available <= 0 || state.isWorking) return;
    emit(state.copyWith(amount: _shown(available), everything: !state.isIn, problem: () => null));
  }

  Future<void> move() async {
    if (!state.hasAmount || state.isOverAvailable || state.isWorking) return;
    emit(state.copyWith(isWorking: true, problem: () => null, approved: false));
    final draft = await _earn.draftMove(
      product: state.product.id,
      direction: state.direction,
      cents: state.cents,
      all: state.everything,
      idempotencyKey: _newKey(),
    );
    if (isClosed) return;
    if (draft case Err(:final failure)) {
      return emit(state.copyWith(isWorking: false, problem: () => _problem(failure, drafted: false)));
    }
    final send = (draft as Ok<DollarSendDraft>).value;
    emit(state.copyWith(movedCents: Money.wholeCents(send.usd)));

    final Result<DollarSendState> outcome;
    try {
      outcome = await _approve(send.sendId, send.approval);
    } on PasskeyCancelled {
      return emit(state.copyWith(isWorking: false, problem: () => null));
    } on Exception {
      return emit(state.copyWith(isWorking: false, problem: () => state.approved ? lostConnection : nothingMoved));
    }
    if (isClosed) return;
    switch (outcome) {
      case Err(:final failure):
        emit(state.copyWith(isWorking: false, problem: () => _problem(failure, drafted: true)));
      case Ok(value: DollarSendState.failed):
        emit(state.copyWith(isWorking: false, stage: EarnMoveStage.failed));
      case Ok():
        emit(state.copyWith(stage: EarnMoveStage.moving));
        await _follow(send.sendId);
        if (!isClosed) emit(state.copyWith(isWorking: false));
    }
  }

  /// Signs and submits, and once more with a renewed approval if the first ran out on the way.
  Future<Result<DollarSendState>> _approve(String sendId, Approval approval) async {
    Future<Result<DollarSendState>> sign(Approval approval) {
      final key = _newKey();
      return _signer.approve(approval, (proof) {
        if (!isClosed) emit(state.copyWith(approved: true));
        return _earn.approve(sendId, proof, idempotencyKey: key);
      });
    }

    final first = await sign(approval);
    if (first case Err(failure: ServerFailure(code: expired))) {
      final renewed = await _earn.renew(sendId);
      if (renewed case Ok(:final value)) return sign(value);
    }
    return first;
  }

  Future<void> _follow(String sendId) async {
    for (var attempt = 0; attempt < pollAttempts; attempt++) {
      if (isClosed) return;
      if (attempt == slowAfter) emit(state.copyWith(isSlow: true));
      final progress = await _earn.progress(sendId);
      if (isClosed) return;
      if (progress case Ok(value: SendProgress.confirmed)) return emit(state.copyWith(stage: EarnMoveStage.done));
      if (progress case Ok(value: SendProgress.failed)) return emit(state.copyWith(stage: EarnMoveStage.failed));
      await Future<void>.delayed(pollInterval);
    }
  }

  String _problem(Failure failure, {required bool drafted}) => switch (failure) {
    ServerFailure(:final message) => message,
    _ => drafted && state.approved ? lostConnection : nothingMoved,
  };

  static String _shown(int cents) => cents % 100 == 0 ? '${cents ~/ 100}' : DollarAmount.decimal(cents);
}
