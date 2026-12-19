import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/format/money.dart';
import '../../domain/entities/deposit_address.dart';
import '../../domain/entities/deposit_source.dart';
import '../../domain/entities/deposit_status.dart';
import '../../domain/entities/money_wallet.dart';
import '../../domain/repositories/deposit_repository.dart';
import '../../domain/repositories/wallet_repository.dart';

enum ReceiveLoad { loading, ready, failed }

/// Money in from another wallet or exchange, on any network fliq reaches. USDC on Solana goes straight to the dollar
/// wallet's own address. Every other network gets an address of its own that lands what arrives as dollars.
final class ReceiveState extends Equatable {
  const ReceiveState({
    this.load = ReceiveLoad.loading,
    this.wallet,
    this.sources = const [],
    this.source = DepositSource.solana,
    this.deposit,
    this.status,
    this.isReserving = false,
    this.problem,
    this.arriving = false,
    required this.now,
  });

  static const _keep = Object();

  final ReceiveLoad load;
  final MoneyWallet? wallet;
  final List<DepositSource> sources;

  /// The network on screen. Starts on USDC on Solana.
  final DepositSource source;
  final DepositAddress? deposit;
  final DepositStatus? status;
  final bool isReserving;
  final String? problem;

  /// True while the Arriving screen is up, from the moment the transfer is seen.
  final bool arriving;

  /// Moves with the watch loop, so an address whose window ran out closes without a status read.
  final DateTime now;

  bool get isSolana => source.isSolanaWallet;

  /// Dollars only. Solana's USDC first, then USDC before USDT, fastest first.
  List<DepositSource> get networks {
    final listed = sources.where((s) => s.group == DepositGroup.dollars && s.available && !s.isSolanaWallet).toList()
      ..sort((a, b) {
        if (a.tokenId != b.tokenId) return a.tokenId == 'usdc' ? -1 : 1;
        return a.etaSeconds.compareTo(b.etaSeconds);
      });
    return [DepositSource.solana, ...listed];
  }

  /// An address takes one transfer: once anything reached it, or its window ran out, it is never shown again.
  bool get addressClosed {
    final deposit = this.deposit;
    if (isSolana || deposit == null) return false;
    return (status?.addressUsedUp ?? false) || !deposit.reservedUntil.isAfter(now);
  }

  /// What to send to, once known. Never an address reserved for another network than the one on screen.
  String? get address {
    if (isSolana) return wallet?.address;
    final deposit = this.deposit;
    if (deposit == null || deposit.source.id != source.id || addressClosed) return null;
    return deposit.address;
  }

  bool get canCopy => address != null && wallet?.canReceive != false;

  String get minimum {
    final minimum = isSolana ? null : deposit?.minimum;
    if (minimum == null || (double.tryParse(minimum) ?? 0) <= 0) return 'None';
    return '${Money.amount(minimum)} ${source.token}';
  }

  String get fee {
    final fee = isSolana ? null : deposit?.fee;
    if (fee == null || (double.tryParse(fee) ?? 0) <= 0) return 'Zero';
    return 'About ${Money.dollars(fee)}';
  }

  String get arrivesIn => source.eta.replaceAll('~', 'about ');

  String get note {
    if (isSolana) return "Only USDC on Solana to this address. Anything else sent here can't be recovered.";
    if (addressClosed) return "This address is closed. Don't send to it again. Get a new address to send more.";
    final deposit = this.deposit;
    final window = deposit == null
        ? ''
        : ' within ${deposit.reservedUntil.difference(now).inMinutes.clamp(1, 1 << 30)} min';
    return 'Send ${source.token} on ${source.chain} once$window. It lands as dollars in your balance. '
        "Other tokens or networks can't be recovered.";
  }

  /// One line on the address screen once the transfer is seen.
  String? get arrival {
    final status = this.status;
    if (status == null || isSolana) return null;
    return switch (status.stage) {
      DepositStage.waiting => null,
      DepositStage.seen || DepositStage.bridging => 'Arriving. It lands in $arrivesIn.',
      DepositStage.landed => "Received. It's in your balance.",
      DepositStage.underpaid => "Less than the minimum arrived, so it's being returned.",
      _ => "This one didn't go through. It's being returned.",
    };
  }

  DepositStage get stage => status?.stage ?? DepositStage.waiting;

  /// Dollars that reach the balance; null until the transfer is seen.
  String? get landing {
    final landed = status?.landed;
    if (landed != null) return landed;
    final received = status?.received;
    if (deposit == null || received == null) return null;
    return deposit!.landing(received);
  }

  ReceiveState copyWith({
    ReceiveLoad? load,
    MoneyWallet? wallet,
    List<DepositSource>? sources,
    DepositSource? source,
    Object? deposit = _keep,
    Object? status = _keep,
    bool? isReserving,
    Object? problem = _keep,
    bool? arriving,
    DateTime? now,
  }) => ReceiveState(
    load: load ?? this.load,
    wallet: wallet ?? this.wallet,
    sources: sources ?? this.sources,
    source: source ?? this.source,
    deposit: identical(deposit, _keep) ? this.deposit : deposit as DepositAddress?,
    status: identical(status, _keep) ? this.status : status as DepositStatus?,
    isReserving: isReserving ?? this.isReserving,
    problem: identical(problem, _keep) ? this.problem : problem as String?,
    arriving: arriving ?? this.arriving,
    now: now ?? this.now,
  );

  @override
  List<Object?> get props => [load, wallet, sources, source, deposit, status, isReserving, problem, arriving, now];
}

final class ReceiveCubit extends Cubit<ReceiveState> {
  ReceiveCubit(this._wallets, this._deposits, {this.pollEvery = const Duration(seconds: 5), DateTime Function()? clock})
    : _clock = clock ?? DateTime.now,
      super(ReceiveState(now: (clock ?? DateTime.now)()));

  final WalletRepository _wallets;
  final DepositRepository _deposits;
  final Duration pollEvery;
  final DateTime Function() _clock;
  Timer? _poll;

  /// The deposit the Arriving screen was opened for, so going back to the address does not open it again.
  String? _arrivedFor;

  /// The wallet and the networks load together. Without the networks, Solana's own address still works.
  Future<void> load() async {
    emit(state.copyWith(load: ReceiveLoad.loading));
    final (wallet, sources) = await (_wallets.wallet(), _deposits.sources()).wait;
    if (isClosed) return;
    final listed = sources.fold((_) => state.sources, (sources) => sources);
    wallet.fold(
      (_) => emit(state.copyWith(load: ReceiveLoad.failed, sources: listed)),
      (wallet) => emit(state.copyWith(load: ReceiveLoad.ready, wallet: wallet, sources: listed)),
    );
    _poll ??= Timer.periodic(pollEvery, (_) => unawaited(tick()));
  }

  /// Another network picked while one was reserving: the old answer is dropped, never shown under the new title.
  Future<void> pick(DepositSource picked) async {
    emit(
      state.copyWith(
        source: picked,
        deposit: null,
        status: null,
        problem: null,
        arriving: false,
        isReserving: !picked.isSolanaWallet,
        now: _clock(),
      ),
    );
    if (picked.isSolanaWallet) return;
    final result = await _deposits.reserve(picked);
    if (isClosed || state.source.id != picked.id) return;
    result.fold(
      (failure) => emit(state.copyWith(isReserving: false, problem: _problem(failure, picked))),
      (deposit) => emit(state.copyWith(isReserving: false, deposit: deposit)),
    );
  }

  static String _problem(Failure failure, DepositSource source) => switch (failure) {
    ServerFailure(status: 400 || 503, :final message) => message,
    _ => "We couldn't get an address on ${source.chain} just now. Try again, or pick another network.",
  };

  /// One beat of the watch loop: reads the deposit until it is final and moves the clock.
  Future<void> tick() async {
    final deposit = state.deposit;
    if (deposit != null && !state.isSolana && !state.stage.isFinal) {
      final result = await _deposits.status(deposit);
      if (isClosed || state.deposit != deposit) return;
      result.fold((_) {}, (status) {
        final opens = status.stage.isSeen && _arrivedFor != deposit.depositId;
        if (opens) _arrivedFor = deposit.depositId;
        emit(state.copyWith(status: status, arriving: opens || state.arriving, now: _clock()));
      });
      return;
    }
    if (!isClosed) emit(state.copyWith(now: _clock()));
  }

  void backToAddress() => emit(state.copyWith(arriving: false));

  /// The address that took a transfer is used up: a fresh one for the same network.
  Future<void> newAddress() => pick(state.source);

  @override
  Future<void> close() {
    _poll?.cancel();
    return super.close();
  }
}
