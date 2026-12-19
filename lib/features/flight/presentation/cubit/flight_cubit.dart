import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/format/money.dart';
import '../../../../core/widgets/coins/coin.dart';
import '../../../../core/widgets/coins/coin_dance.dart';
import '../../../activity/domain/entities/activity_line.dart';
import '../../../cash_out/domain/entities/cash_out.dart';
import '../../../cash_out/domain/repositories/cash_out_repository.dart';
import '../../domain/flight_trip.dart';

final class FlightState extends Equatable {
  const FlightState({
    this.trip,
    this.stage = FlightStage.idle,
    this.outcome = FlightOutcome.moving,
    this.isAccepted = false,
    this.startedAt,
    this.leavesAt,
    this.spinsFrom,
  });

  final FlightTrip? trip;
  final FlightStage stage;
  final FlightOutcome outcome;
  final bool isAccepted;
  final DateTime? startedAt;
  final DateTime? leavesAt;

  /// When the coin in the pill began its spin.
  final DateTime? spinsFrom;

  /// The animation covers the app.
  bool get isCovering => stage == FlightStage.flying || stage == FlightStage.leaving;

  /// The pill is in place from the moment the send is taken, under the animation, so the last coin has somewhere to land.
  bool get isOnHome => trip != null && isAccepted;

  /// "Sending ₦68,816", then "Sent ₦68,816". The amount hides with the balance.
  String title({bool hidesAmount = false}) {
    final trip = this.trip;
    if (trip == null) return '';
    final (moving, done) = trip.isIncoming ? ('Receiving', 'Received') : ('Sending', 'Sent');
    return switch (outcome) {
      FlightOutcome.moving => hidesAmount ? moving : '$moving ${trip.amount}',
      FlightOutcome.sent => hidesAmount ? done : '$done ${trip.amount}',
      FlightOutcome.returned => 'Sent back to you',
      FlightOutcome.failed => trip.isIncoming ? "Didn't arrive" : "Didn't go through",
    };
  }

  FlightState copyWith({
    FlightTrip? Function()? trip,
    FlightStage? stage,
    FlightOutcome? outcome,
    bool? isAccepted,
    DateTime? startedAt,
    DateTime? Function()? leavesAt,
    DateTime? spinsFrom,
  }) => FlightState(
    trip: trip == null ? this.trip : trip(),
    stage: stage ?? this.stage,
    outcome: outcome ?? this.outcome,
    isAccepted: isAccepted ?? this.isAccepted,
    startedAt: startedAt ?? this.startedAt,
    leavesAt: leavesAt == null ? this.leavesAt : leavesAt(),
    spinsFrom: spinsFrom ?? this.spinsFrom,
  );

  @override
  List<Object?> get props => [trip?.id, trip?.key, stage, outcome, isAccepted, startedAt, leavesAt, spinsFrom];
}

/// Money on the move, as on the iPhone. What the person just sent, from the moment it is approved until it lands: the
/// coins crossing over, then the pill at the top of Home that says Sending and, once the bank is paid, Sent. It lives
/// above every screen, so leaving one never stops it. Money coming in has the same pill: Receiving, then Received.
final class FlightCubit extends Cubit<FlightState> {
  FlightCubit(this._cashOuts, {DateTime Function()? clock, this.pollEvery = const Duration(seconds: 3)})
    : _clock = clock ?? DateTime.now,
      super(const FlightState());

  /// The app's flight, or none where nothing provides one (a screen shown on its own).
  static FlightCubit? maybeOf(BuildContext context) {
    try {
      return context.read<FlightCubit>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  /// Nothing under the animation should ever be seen changing, so Home is put in place only once it is covered.
  static const coversAfter = Duration(milliseconds: 400);

  /// How long Home gets to settle before it shows through.
  static const settles = Duration(milliseconds: 300);

  /// The pill says Sending for at least this long, or a bank that pays at once makes it flash by.
  static const showsSendingFor = Duration(milliseconds: 1400);

  /// Older ones stay in the list: something a day late is not "on its way".
  static const adoptsWithin = Duration(hours: 24);

  /// How long Sent stays on Home.
  static const staysFor = Duration(seconds: 6);

  final CashOutRepository _cashOuts;
  final DateTime Function() _clock;
  final Duration pollEvery;

  Timer? _flying;
  Timer? _poller;
  DateTime? _acceptedAt;
  var _wantsHome = false;

  /// Money whose end was already shown. A history read a moment too early must not bring it back as Sending.
  final _finished = <String>{};

  /// The send was approved. Nothing has moved yet, so nothing here says it has.
  void begin(FlightTrip trip, {bool animated = true}) {
    if (state.trip?.id == trip.id) return;
    _reset();
    final now = _clock();
    emit(
      FlightState(
        trip: trip,
        stage: animated ? FlightStage.flying : FlightStage.idle,
        startedAt: now,
        spinsFrom: now.add(_ready),
      ),
    );
    if (animated) _flying = Timer.periodic(const Duration(milliseconds: 16), (_) => _fly(trip.id));
  }

  /// The animation's clock starts with its first frame, so a slow first draw never eats the opening.
  void opened(int id) {
    if (state.trip?.id != id || state.stage != FlightStage.flying || state.leavesAt != null || state.isAccepted) return;
    final now = _clock();
    emit(state.copyWith(startedAt: now, spinsFrom: now.add(_ready)));
  }

  /// The send was refused: back to the screen it came from, which says why.
  void cancel(int id) {
    if (state.trip?.id == id) _clear();
  }

  /// The send was taken. Completes once the screen underneath can change unseen.
  Future<void> accept(int id, {String? key}) async {
    final trip = state.trip;
    if (trip == null || trip.id != id || state.isAccepted) return;
    if (key != null) emit(state.copyWith(trip: () => trip.withKey(key)));
    if (state.stage == FlightStage.flying) {
      final covered = coversAfter - _clock().difference(state.startedAt!);
      if (covered > Duration.zero) await Future<void>.delayed(covered);
      if (isClosed || state.trip?.id != id) return;
    } else {
      emit(state.copyWith(stage: FlightStage.home));
    }
    _acceptedAt = _clock();
    emit(state.copyWith(isAccepted: true));
  }

  /// A tap on the animation: straight to Home, as soon as the send has been taken.
  void skip() => _wantsHome = true;

  static final _ready = Duration(microseconds: (CoinDance.ready * 1e6).round());
  static final _leaving = Duration(microseconds: (CoinDance.leaving * 1e6).round());

  void _fly(int id) {
    if (isClosed || state.trip?.id != id || state.stage != FlightStage.flying) return _flying?.cancel();
    final acceptedAt = _acceptedAt;
    final now = _clock();
    if (acceptedAt == null || now.difference(acceptedAt) < settles) return;
    if (_wantsHome) {
      _flying?.cancel();
      return emit(state.copyWith(stage: FlightStage.home));
    }
    if (now.difference(state.startedAt!) >= _ready) {
      _flying?.cancel();
      emit(state.copyWith(stage: FlightStage.leaving, leavesAt: () => now));
      _flying = Timer(_leaving, () {
        if (!isClosed && state.trip?.id == id) emit(state.copyWith(stage: FlightStage.home));
      });
    }
  }

  /// Watches a cash-out until the bank is paid or the money comes back.
  void follow(String cashOutId) {
    final id = state.trip?.id;
    if (id == null) return;
    _poller?.cancel();
    _poller = Timer.periodic(pollEvery, (_) async {
      final result = await _cashOuts.cashOut(cashOutId);
      if (isClosed || state.trip?.id != id) return _poller?.cancel();
      result.fold((_) {}, (cashOut) {
        final outcome = switch (cashOut.phase) {
          CashOutPhase.paid => FlightOutcome.sent,
          CashOutPhase.refunded => FlightOutcome.returned,
          CashOutPhase.failed => FlightOutcome.failed,
          // The bank hasn't confirmed: it is still on its way until it does.
          CashOutPhase.moving || CashOutPhase.returning => null,
        };
        if (outcome == null) return;
        _poller?.cancel();
        unawaited(finish(id, outcome));
      });
    });
  }

  Future<void> finish(int id, FlightOutcome outcome) async {
    while (!isClosed && state.trip?.id == id && state.stage != FlightStage.home) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    if (isClosed || state.trip?.id != id) return;
    await Future<void>.delayed(showsSendingFor);
    if (isClosed || state.trip?.id != id || state.outcome != FlightOutcome.moving) return;
    if (state.trip?.key case final key?) _finished.add(key);
    emit(state.copyWith(outcome: outcome));
  }

  /// Read, or its few seconds are up.
  void dismiss() {
    if (state.trip?.key case final key?) _finished.add(key);
    _clear();
  }

  /// Signing out: the next account must not see this one's money.
  void forget() {
    _clear();
    _finished.clear();
  }

  void _reset() {
    _flying?.cancel();
    _poller?.cancel();
    _acceptedAt = null;
    _wantsHome = false;
  }

  /// The outcome stays as it was, so the pill doesn't flash back to Sending as it leaves.
  void _clear() {
    _reset();
    if (!isClosed) emit(FlightState(outcome: state.outcome));
  }

  static String keyOf(ActivityLine line) =>
      line.cashOutId ?? (line.id.startsWith('act_') ? line.id.substring(4) : line.id);

  /// True for the row the pill is already showing, so Home doesn't show it twice.
  bool shows(ActivityLine line) => state.trip != null && state.trip?.key == keyOf(line);

  /// True once the pill has told this row's story, so a late history doesn't show it as on its way again.
  bool hasEnded(ActivityLine line) => _finished.contains(keyOf(line));

  /// Picks up money still moving when the app opens again, out or in, and follows it to its end.
  void sync(List<ActivityLine> lines, {DateTime? now}) {
    final at = now ?? _clock();
    final trip = state.trip;
    if (trip != null) {
      final line = lines.where(shows).firstOrNull;
      if (line == null || state.outcome != FlightOutcome.moving) return;
      final ended = switch (line.outcome) {
        ActivityOutcome.moving => null,
        ActivityOutcome.done => FlightOutcome.sent,
        ActivityOutcome.refunded => trip.isIncoming ? FlightOutcome.failed : FlightOutcome.returned,
        ActivityOutcome.refused || ActivityOutcome.failed => FlightOutcome.failed,
      };
      if (ended != null) unawaited(finish(trip.id, ended));
      return;
    }
    bool fresh(ActivityLine line) =>
        line.isMoving && at.difference(line.item.at) < adoptsWithin && !_finished.contains(keyOf(line));
    final line =
        lines.where((line) => fresh(line) && const {'Cash out', 'Sent'}.contains(line.category)).firstOrNull ??
        lines.where((line) => fresh(line) && line.isIncoming).firstOrNull;
    if (line == null) return;
    emit(FlightState(trip: tripOf(line), stage: FlightStage.home, isAccepted: true, spinsFrom: at));
  }

  /// A row from Activity, as the pill says it.
  static FlightTrip tripOf(ActivityLine line) {
    if (line.isIncoming && line.item.usd != null) {
      return FlightTrip(
        to: line.title,
        amount: Money.dollars(line.item.usd!),
        coin: line.badge is NigerianBankBadge ? naira : const CashFace(r'$'),
        isIncoming: true,
        key: keyOf(line),
      );
    }
    final amount = line.amount.replaceAll(RegExp(r'^[+\-−]+'), '');
    final symbol = RegExp(r'^[^\d]*').firstMatch(amount)?.group(0)?.trim() ?? '';
    return FlightTrip(
      to: line.title,
      amount: amount,
      symbol: symbol,
      decimals: 0,
      coin: symbol.isEmpty || symbol == r'$' ? const CashFace(r'$') : CashFace(symbol),
      isIncoming: line.isIncoming,
      key: keyOf(line),
    );
  }

  @override
  Future<void> close() {
    _reset();
    return super.close();
  }
}
