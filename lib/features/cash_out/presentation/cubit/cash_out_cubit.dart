import 'dart:async';
import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../../core/format/money.dart';
import '../../../../core/passkey/passkey_stamper.dart';
import '../../../../core/passkey/send_signer.dart';
import '../../../home/domain/repositories/balance_repository.dart';
import '../../../pay/domain/entities/dollar_amount.dart';
import '../../../pay/domain/entities/dollar_send.dart';
import '../../../pay/domain/entities/payee.dart';
import '../../domain/entities/cash_out.dart';
import '../../domain/entities/cash_out_quote.dart';
import '../../domain/entities/cash_out_rate.dart';
import '../../domain/entities/payout_country.dart';
import '../../domain/repositories/cash_out_repository.dart';

enum CashOutStep { amount, confirm, tracking }

/// The currency the keypad types in.
enum AmountUnit { dollars, local }

final class CashOutState extends Equatable {
  const CashOutState({
    required this.payee,
    required this.now,
    this.unit = AmountUnit.dollars,
    this.amount = '',
    this.availableCents,
    this.rate,
    this.step = CashOutStep.amount,
    this.isQuoting = false,
    this.isSending = false,
    this.quote,
    this.quotedAt,
    this.cashOut,
    this.error,
  });

  /// How long a drafted cash-out is offered before Confirm asks for a fresh one, as on the iPhone.
  static const quoteLifetime = Duration(seconds: 120);

  final BankPayee payee;
  final DateTime now;
  final AmountUnit unit;

  /// Always in [unit]: dollars with up to two places, or whole local units.
  final String amount;
  final int? availableCents;
  final CashOutRate? rate;
  final CashOutStep step;
  final bool isQuoting;
  final bool isSending;
  final CashOutQuote? quote;
  final DateTime? quotedAt;
  final CashOut? cashOut;
  final String? error;

  PayoutCountry get country => PayoutCountry.of(payee.country);

  bool get typesDollars => unit == AmountUnit.dollars;

  /// The dollars typed, or what the typed local amount costs at the shown rate.
  int get cents => typesDollars ? DollarAmount.cents(amount) : (rate?.centsFor(int.tryParse(amount) ?? 0) ?? 0);

  /// Roughly what lands, in whole local units, before there is a quote.
  int? get estimateLocal => typesDollars ? rate?.localFor(cents) : int.tryParse(amount) ?? 0;

  bool get isOverBalance => availableCents != null && cents > availableCents!;

  bool get canContinue => cents > 0 && !isOverBalance && !isQuoting && step == CashOutStep.amount;

  bool get canSwitchUnit => rate != null;

  int get secondsLeft {
    final quotedAt = this.quotedAt;
    if (quotedAt == null) return 0;
    final left = quoteLifetime - now.difference(quotedAt);
    return left.isNegative ? 0 : (left.inMilliseconds + 999) ~/ 1000;
  }

  bool get isExpired => secondsLeft == 0;

  /// The quoted amount and its fee come to more than the balance holds.
  bool get isOverBalanceWithFees {
    final quote = this.quote;
    return quote != null && availableCents != null && quote.totalCents > availableCents!;
  }

  /// The most the balance can cash out once the quoted fee is kept back, down to the cent.
  int? get mostWithFees {
    final quote = this.quote;
    final available = availableCents;
    if (quote == null || available == null) return null;
    return max(0, available - quote.feeCents);
  }

  String? get overBalanceWithFeesMessage => isOverBalanceWithFees && mostWithFees != null
      ? 'With fees, the most you can cash out is ${Money.dollars(DollarAmount.decimal(mostWithFees!))}.'
      : null;

  bool get canSend => step == CashOutStep.confirm && !isSending && !isQuoting && !isExpired && !isOverBalanceWithFees;

  CashOutState copyWith({
    DateTime? now,
    AmountUnit? unit,
    String? amount,
    int? availableCents,
    CashOutRate? rate,
    CashOutStep? step,
    bool? isQuoting,
    bool? isSending,
    CashOutQuote? Function()? quote,
    DateTime? Function()? quotedAt,
    CashOut? Function()? cashOut,
    String? error,
  }) => CashOutState(
    payee: payee,
    now: now ?? this.now,
    unit: unit ?? this.unit,
    amount: amount ?? this.amount,
    availableCents: availableCents ?? this.availableCents,
    rate: rate ?? this.rate,
    step: step ?? this.step,
    isQuoting: isQuoting ?? this.isQuoting,
    isSending: isSending ?? this.isSending,
    quote: quote == null ? this.quote : quote(),
    quotedAt: quotedAt == null ? this.quotedAt : quotedAt(),
    cashOut: cashOut == null ? this.cashOut : cashOut(),
    error: error,
  );

  @override
  List<Object?> get props => [
    payee,
    now,
    unit,
    amount,
    availableCents,
    rate,
    step,
    isQuoting,
    isSending,
    quote,
    quotedAt,
    cashOut,
    error,
  ];
}

/// Cashing out to a saved bank or mobile money account: amount, a held quote, the passkey, then following the payout
/// until the bank is paid or the dollars come back.
final class CashOutCubit extends Cubit<CashOutState> {
  CashOutCubit({
    required BankPayee payee,
    required this._cashOuts,
    required this._balances,
    required this._signer,
    this.tickEvery = const Duration(seconds: 1),
    this.pollEvery = const Duration(seconds: 2),
    this.renewAfter = const Duration(seconds: 5),
    DateTime Function()? clock,
    String Function()? newKey,
  }) : _clock = clock ?? DateTime.now,
       _newKey = newKey ?? _randomKey,
       super(CashOutState(payee: payee, now: (clock ?? DateTime.now)()));

  /// Whole local units, up to ten digits.
  static final _localShape = RegExp(r'^\d{0,10}$');

  final CashOutRepository _cashOuts;
  final BalanceRepository _balances;
  final SendSigner _signer;
  final Duration tickEvery;
  final Duration pollEvery;

  /// A request to approve older than this is renewed first: Solana forgets a prepared send after about 30 seconds.
  final Duration renewAfter;
  final DateTime Function() _clock;
  final String Function() _newKey;

  Timer? _ticker;
  Timer? _poller;
  DateTime? _approvalAt;
  bool _isMax = false;

  /// Kept for a draft that may have reached the API, so asking again cannot open a second payout.
  String? _draftKey;
  String? _draftKeyFor;

  /// One key per request to approve and per kind of proof, so a retried approval is the same approval, and the
  /// passkey's approval after a refused device key is a new one.
  final _approveKeys = <Type, String>{};
  String? _approveKeyFor;

  Future<void> load() async {
    final (balance, rate) = await (_balances.balance(), _cashOuts.rate(state.country)).wait;
    if (isClosed) return;
    final available = balance.fold((_) => null, (balance) => DollarAmount.cents(balance.usd));
    final shown = rate.fold((_) => null, (rate) => rate);
    emit(state.copyWith(availableCents: available, rate: shown));
  }

  void type(String next) {
    final String cleaned;
    if (state.typesDollars) {
      cleaned = DollarAmount.typed(next, previous: state.amount);
    } else {
      final digits = next.replaceFirst(RegExp('^0+'), '');
      cleaned = _localShape.hasMatch(digits) ? digits : state.amount;
    }
    _isMax = false;
    emit(state.copyWith(amount: cleaned));
  }

  void delete() {
    if (state.amount.isEmpty) return;
    type(state.amount.substring(0, state.amount.length - 1));
  }

  void clear() => type('');

  /// Types in the other currency from here on, carrying the amount across at the shown rate.
  void switchUnit() {
    if (!state.canSwitchUnit) return;
    if (state.typesDollars) {
      final carried = state.amount.isEmpty ? '' : '${state.estimateLocal ?? ''}';
      emit(state.copyWith(unit: AmountUnit.local, amount: carried == '0' ? '' : carried));
    } else {
      final carried = state.amount.isEmpty ? '' : DollarAmount.decimal(state.cents).replaceFirst(RegExp(r'\.00$'), '');
      emit(state.copyWith(unit: AmountUnit.dollars, amount: carried));
    }
  }

  /// Everything in the balance that can go out once the partner's fee is kept back. Brought down if the draft says the
  /// fee is higher.
  void useMax() {
    final available = state.availableCents;
    if (available == null) return;
    _fill(_mostFromBalance(available, keepingCents: 3, perMille: 5));
    _isMax = true;
  }

  Future<void> quote() async {
    if (!state.canContinue) return;
    await _draft(DollarAmount.decimal(state.cents));
  }

  /// The rate ran out on Confirm: the same amount, quoted again.
  Future<void> newQuote() async {
    final quote = state.quote;
    if (quote == null || state.isQuoting || state.isSending) return;
    await _draft(DollarAmount.decimal(quote.usdCents));
  }

  /// Cashes out the most the balance can cover once fees are kept back, with a fresh quote.
  Future<void> useMostWithFees() async {
    final most = state.mostWithFees;
    if (most == null || most <= 0 || state.isQuoting || state.isSending) return;
    _fill(most);
    await _draft(DollarAmount.decimal(most));
  }

  void back() {
    if (state.step != CashOutStep.confirm || state.isSending) return;
    _ticker?.cancel();
    emit(state.copyWith(step: CashOutStep.amount, quote: () => null, quotedAt: () => null));
  }

  /// After a refund or a payout that didn't go through: the same account and amount, from the start.
  void tryAgain() {
    _poller?.cancel();
    emit(state.copyWith(step: CashOutStep.amount, quote: () => null, quotedAt: () => null, cashOut: () => null));
    unawaited(load());
  }

  /// Moves the countdown on Confirm.
  void tick() {
    if (!isClosed) emit(state.copyWith(now: _clock(), error: state.error));
  }

  /// [onSigned] runs once the send is approved and handed over, before anything is known to have moved: the coins start
  /// crossing then, as on the iPhone.
  Future<void> send({void Function()? onSigned}) async {
    final quote = state.quote;
    if (quote == null || !state.canSend) return;
    emit(state.copyWith(isSending: true));

    var approval = quote.approval;
    final approvalAt = _approvalAt;
    if (approvalAt == null || _clock().difference(approvalAt) >= renewAfter) {
      final renewed = await _cashOuts.renew(quote.sendId);
      if (isClosed) return;
      switch (renewed) {
        case Err(failure: ServerFailure(status: 409)):
          // Approved already, from an earlier try whose answer was lost.
          return _follow(quote);
        case Err(failure: ServerFailure(status: 410)):
          return emit(
            state.copyWith(isSending: false, quotedAt: () => null, error: 'The rate ran out. Get a new quote.'),
          );
        case Err(:final failure):
          return emit(state.copyWith(isSending: false, error: _nothingMoved(failure)));
        case Ok(value: final fresh):
          approval = fresh;
          _approvalAt = _clock();
          emit(state.copyWith(isSending: true, quote: () => quote.withApproval(fresh)));
      }
    }

    if (_approveKeyFor != approval.body) {
      _approveKeys.clear();
      _approveKeyFor = approval.body;
    }
    final Result<DollarSendState> approved;
    try {
      approved = await _signer.approve(approval, (proof) {
        onSigned?.call();
        return _cashOuts.approve(
          quote.sendId,
          proof,
          idempotencyKey: _approveKeys.putIfAbsent(proof.runtimeType, _newKey),
        );
      });
    } on PasskeyCancelled {
      if (!isClosed) emit(state.copyWith(isSending: false));
      return;
    } on Object {
      if (!isClosed) emit(state.copyWith(isSending: false, error: "The payout didn't start. Nothing moved."));
      return;
    }
    if (isClosed) return;
    approved.fold(
      (failure) =>
          emit(state.copyWith(isSending: false, quotedAt: _expiresOn(failure), error: _approveProblem(failure))),
      (outcome) => outcome == DollarSendState.failed
          ? emit(state.copyWith(isSending: false, quotedAt: () => null, error: "It didn't go through. Nothing moved."))
          : _follow(quote),
    );
  }

  /// One beat of following the payout, until it is paid or closed.
  Future<void> poll() async {
    final current = state.cashOut;
    if (current == null || current.stage.isFinal || state.quote?.cashOutId == null) return _poller?.cancel();
    final next = await _cashOuts.cashOut(current.id);
    if (isClosed) return;
    next.fold((_) {}, (next) {
      if (next != state.cashOut) emit(state.copyWith(cashOut: () => next));
      if (next.stage.isFinal) _poller?.cancel();
    });
  }

  Future<void> _draft(String usd) async {
    final request = '${state.payee.recipientId}|$usd';
    if (_draftKeyFor != request) {
      _draftKey = _newKey();
      _draftKeyFor = request;
    }
    emit(state.copyWith(isQuoting: true));
    var result = await _cashOuts.draft(recipientId: state.payee.recipientId, usd: usd, idempotencyKey: _draftKey!);
    if (isClosed) return;
    if (_isMax && _isShort(result) && state.availableCents != null) {
      final smaller = _mostFromBalance(state.availableCents!, keepingCents: 25, perMille: 20);
      if (smaller > 0) {
        _fill(smaller);
        emit(state.copyWith(isQuoting: true));
        final retry = DollarAmount.decimal(smaller);
        _draftKey = _newKey();
        _draftKeyFor = '${state.payee.recipientId}|$retry';
        result = await _cashOuts.draft(recipientId: state.payee.recipientId, usd: retry, idempotencyKey: _draftKey!);
        if (isClosed) return;
      }
    }
    result.fold(
      (failure) {
        // A draft that may have reached the API keeps its key; one that was turned down gets a new one next time.
        if (!_mayHaveLanded(failure)) _draftKeyFor = null;
        emit(state.copyWith(isQuoting: false, error: _quoteProblem(failure)));
      },
      (quote) {
        _draftKeyFor = null;
        _approvalAt = _clock();
        final now = _clock();
        final next = state.copyWith(
          isQuoting: false,
          step: CashOutStep.confirm,
          quote: () => quote,
          quotedAt: () => now,
          now: now,
        );
        emit(next.copyWith(error: next.overBalanceWithFeesMessage));
        _ticker?.cancel();
        _ticker = Timer.periodic(tickEvery, (_) => tick());
      },
    );
  }

  void _follow(CashOutQuote quote) {
    _ticker?.cancel();
    emit(
      state.copyWith(
        isSending: false,
        step: CashOutStep.tracking,
        cashOut: () => CashOut(id: quote.cashOutId ?? quote.sendId, stage: CashOutStage.withProvider),
      ),
    );
    if (quote.cashOutId == null) return;
    _poller?.cancel();
    _poller = Timer.periodic(pollEvery, (_) => unawaited(poll()));
  }

  void _fill(int cents) {
    _isMax = false;
    emit(
      state.copyWith(unit: AmountUnit.dollars, amount: DollarAmount.decimal(cents).replaceFirst(RegExp(r'\.00$'), '')),
    );
  }

  /// The partner took $0.024 on $6.50 (17 Dec 2026), so Max keeps back a little more than that.
  static int _mostFromBalance(int cents, {required int keepingCents, required int perMille}) {
    final kept = max(keepingCents, (cents * perMille + 999) ~/ 1000);
    return max(0, cents - kept);
  }

  static bool _isShort<T>(Result<T> result) => switch (result) {
    Err<T>(failure: ServerFailure(code: 'insufficient_balance')) => true,
    _ => false,
  };

  static bool _mayHaveLanded(Failure failure) =>
      failure is OfflineFailure || (failure is ServerFailure && failure.status >= 500);

  static String _quoteProblem(Failure failure) => failure.message;

  static String _nothingMoved(Failure failure) =>
      failure is ServerFailure ? '${failure.message} Nothing moved.' : failure.message;

  static String _approveProblem(Failure failure) => switch (failure) {
    OfflineFailure() => 'We lost the connection after you approved it. Check Activity before trying again.',
    ServerFailure(status: 410) => 'That took too long, so nothing moved. Try again.',
    _ => _nothingMoved(failure),
  };

  /// The network refused this one for good: only a new quote can go on. Otherwise the held rate stays.
  DateTime? Function()? _expiresOn(Failure failure) {
    if (failure is ServerFailure && failure.status == 410) _approvalAt = null;
    return failure is ServerFailure && failure.code == 'chain_unavailable' ? () => null : null;
  }

  static String _randomKey() {
    final random = Random.secure();
    return List.generate(16, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
  }

  @override
  Future<void> close() {
    _ticker?.cancel();
    _poller?.cancel();
    return super.close();
  }
}
