import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/result.dart';
import '../../../../core/passkey/passkey_stamper.dart';
import '../../../../core/passkey/send_signer.dart';
import '../../../home/domain/repositories/balance_repository.dart';
import '../../../identity/domain/entities/identity_words.dart';
import '../../../pay/domain/entities/dollar_amount.dart';
import '../../../pay/domain/entities/dollar_send.dart';
import '../../../pay/domain/entities/payee.dart';
import '../../../pay/domain/repositories/dollar_send_repository.dart';
import '../../domain/entities/saved_wallet.dart';
import '../../domain/entities/wallet_chain.dart';
import '../../domain/repositories/wallet_book_repository.dart';

enum WalletSendStage { address, amount, sending, done, failed }

final class WalletSendState extends Equatable {
  const WalletSendState({
    this.stage = WalletSendStage.address,
    this.address = '',
    this.chain = WalletChain.solana,
    this.amount = '',
    this.balanceCents,
    this.saved = const [],
    this.problem,
    this.isWorking = false,
    this.approved = false,
    this.leftSolana = false,
    this.receives,
    this.receivesToken = 'USDC',
    this.offersToSave = false,
    this.walletName,
  });

  final WalletSendStage stage;
  final String address;

  /// The network the address is on. A Solana or Tron address picks its own; an 0x address works on several, so the
  /// person picks, starting on Base.
  final WalletChain chain;
  final String amount;
  final int? balanceCents;
  final List<SavedWallet> saved;
  final String? problem;
  final bool isWorking;

  /// Set once the passkey approved, so the progress shows that step done.
  final bool approved;
  final bool leftSolana;

  /// For a send to another network: what lands there after the swap.
  final String? receives;
  final String receivesToken;

  /// After a send to an address with no name, the app offers to name it.
  final bool offersToSave;
  final String? walletName;

  int get cents => DollarAmount.cents(amount);

  bool get hasAmount => cents > 0;

  bool get isOverBalance => balanceCents != null && cents > balanceCents!;

  bool get isBelowMinimum => hasAmount && cents < chain.minimumCents;

  bool get needsNetworkChoice => SendAddress.isEvm(address.trim());

  String get shortAddress => SendAddress.short(address);

  String? get minimumNote =>
      isBelowMinimum ? 'The smallest send to ${chain.label} is \$${DollarAmount.decimal(chain.minimumCents)}.' : null;

  /// Answers while the user pastes. The API checks again.
  String? get addressProblem {
    final text = address.trim();
    if (text.isEmpty) return null;
    if (text.endsWith('.near')) {
      return "That's a NEAR address. Send to a fliq name instead, or paste an address on another network.";
    }
    if (!SendAddress.isEvm(text) && !SendAddress.isTron(text) && (text.startsWith('0x') || text.startsWith('T'))) {
      return SendAddress.problem(text, chain);
    }
    if (WalletChain.guess(text) == null && !SendAddress.isEvm(text)) {
      return "That isn't a wallet address we know. Copy it again from the wallet.";
    }
    return SendAddress.problem(text, chain);
  }

  bool get canContinue => address.trim().isNotEmpty && addressProblem == null;

  bool get canSend => hasAmount && !isOverBalance && !isBelowMinimum && !isWorking;

  WalletSendState copyWith({
    WalletSendStage? stage,
    String? address,
    WalletChain? chain,
    String? amount,
    int? balanceCents,
    List<SavedWallet>? saved,
    String? Function()? problem,
    bool? isWorking,
    bool? approved,
    bool? leftSolana,
    String? receives,
    String? receivesToken,
    bool? offersToSave,
    String? Function()? walletName,
  }) => WalletSendState(
    stage: stage ?? this.stage,
    address: address ?? this.address,
    chain: chain ?? this.chain,
    amount: amount ?? this.amount,
    balanceCents: balanceCents ?? this.balanceCents,
    saved: saved ?? this.saved,
    problem: problem == null ? this.problem : problem(),
    isWorking: isWorking ?? this.isWorking,
    approved: approved ?? this.approved,
    leftSolana: leftSolana ?? this.leftSolana,
    receives: receives ?? this.receives,
    receivesToken: receivesToken ?? this.receivesToken,
    offersToSave: offersToSave ?? this.offersToSave,
    walletName: walletName == null ? this.walletName : walletName(),
  );

  @override
  List<Object?> get props => [
    stage,
    address,
    chain,
    amount,
    balanceCents,
    saved,
    problem,
    isWorking,
    approved,
    leftSolana,
    receives,
    receivesToken,
    offersToSave,
    walletName,
  ];
}

/// Dollars from the balance to a wallet on any network fliq reaches, as the iPhone's WalletSendModel: paste the
/// address, check the network, pick the amount, swipe, watch it land.
final class WalletSendCubit extends Cubit<WalletSendState> {
  WalletSendCubit({
    required this._sends,
    required this._wallets,
    required this._balances,
    required this._signer,
    String address = '',
    WalletChain? chain,
    List<SavedWallet> saved = const [],
    this.pollEvery = const Duration(milliseconds: 500),
    this.crossingEvery = const Duration(seconds: 2),
  }) : super(WalletSendState(address: address.trim(), saved: saved)) {
    if (chain != null) {
      emit(state.copyWith(chain: chain));
    } else {
      _detectChain();
    }
    if (state.canContinue && address.isNotEmpty) toAmount();
  }

  final DollarSendRepository _sends;
  final WalletBookRepository _wallets;
  final BalanceRepository _balances;
  final SendSigner _signer;
  final Duration pollEvery;
  final Duration crossingEvery;

  Future<void> load() async {
    final (balance, saved) = await (_balances.balance(), _wallets.saved()).wait;
    if (isClosed) return;
    emit(
      state.copyWith(
        balanceCents: balance.fold((_) => state.balanceCents, (value) => DollarAmount.cents(value.usd)),
        saved: saved.fold((_) => state.saved, (list) => list),
        walletName: () => _nameOf(state.address, state.chain),
      ),
    );
  }

  void addressChanged(String text) {
    emit(state.copyWith(address: text, problem: () => null));
    _detectChain();
  }

  void paste(String? text) {
    if (text == null) return;
    addressChanged(text.trim());
  }

  void chooseChain(WalletChain chain) => emit(state.copyWith(chain: chain));

  /// Picks the network from the address as it is pasted or typed.
  void _detectChain() {
    final text = state.address.trim();
    if (SendAddress.isEvm(text)) {
      if (!WalletChain.evm.contains(state.chain)) emit(state.copyWith(chain: WalletChain.base));
    } else if (WalletChain.guess(text) case final guessed?) {
      emit(state.copyWith(chain: guessed));
    }
  }

  /// A saved wallet goes straight to the amount with its network set.
  void pick(SavedWallet wallet) {
    final chain = wallet.network;
    if (chain == null) return;
    emit(state.copyWith(address: wallet.address, chain: chain, problem: () => null));
    toAmount();
  }

  void toAmount() {
    if (!state.canContinue) return;
    emit(
      state.copyWith(
        address: state.address.trim(),
        stage: WalletSendStage.amount,
        problem: () => null,
        walletName: () => _nameOf(state.address.trim(), state.chain),
      ),
    );
  }

  void backToAddress() => emit(state.copyWith(stage: WalletSendStage.address, problem: () => null));

  void type(String next) => emit(
    state.copyWith(
      amount: DollarAmount.typed(next, previous: state.amount),
      problem: () => null,
    ),
  );

  void delete() {
    if (state.amount.isEmpty) return;
    emit(state.copyWith(amount: state.amount.substring(0, state.amount.length - 1), problem: () => null));
  }

  void clear() => emit(state.copyWith(amount: '', problem: () => null));

  void sendAll() {
    final balance = state.balanceCents;
    if (balance == null) return;
    emit(state.copyWith(amount: DollarAmount.decimal(balance), problem: () => null));
  }

  Future<void> send() async {
    if (!state.canSend) return;
    emit(state.copyWith(isWorking: true, problem: () => null));
    final payee = WalletPayee(address: state.address, chain: state.chain.code, label: state.walletName);
    final drafted = await _sends.draft(payee, DollarAmount.decimal(state.cents));
    if (isClosed) return;
    final DollarSendDraft draft;
    switch (drafted) {
      case Ok(:final value):
        draft = value;
      case Err(:final failure):
        return emit(state.copyWith(isWorking: false, problem: () => IdentityWords.message(failure)));
    }
    if (draft.crossingId != null) {
      emit(state.copyWith(receives: draft.receiveAmount, receivesToken: draft.receiveCurrency));
    }
    final DollarSendState outcome;
    try {
      final result = await _signer.approve(draft.approval, (proof) {
        if (!isClosed) emit(state.copyWith(approved: true));
        return _sends.approve(draft.sendId, proof);
      });
      final failure = result.fold((failure) => failure, (_) => null);
      if (failure != null) {
        return emit(state.copyWith(isWorking: false, approved: false, problem: () => IdentityWords.message(failure)));
      }
      outcome = result.fold((_) => DollarSendState.failed, (value) => value);
    } on PasskeyCancelled {
      return emit(state.copyWith(isWorking: false, approved: false));
    } on Exception {
      if (state.approved) {
        // Approved, then the answer was lost: it may have gone out. Follow it rather than offer a second swipe.
        emit(state.copyWith(isWorking: false, stage: WalletSendStage.sending));
        return _follow(draft);
      }
      return emit(
        state.copyWith(
          isWorking: false,
          problem: () => "We couldn't send it just now. Nothing left your balance. Try again.",
        ),
      );
    }
    if (isClosed) return;
    if (outcome == DollarSendState.failed) {
      return emit(state.copyWith(isWorking: false, stage: WalletSendStage.failed));
    }
    emit(state.copyWith(isWorking: false, stage: WalletSendStage.sending, approved: true));
    await _follow(draft);
  }

  /// Follows the send until Solana confirms it or it fails, then the crossing to another network, if any.
  Future<void> _follow(DollarSendDraft draft) async {
    for (var attempt = 0; attempt < 200; attempt++) {
      if (isClosed) return;
      final progress = (await _wallets.progress(draft.sendId)).fold((_) => null, (value) => value);
      if (isClosed) return;
      if (progress != null && progress.isFailed) return emit(state.copyWith(stage: WalletSendStage.failed));
      if (progress != null && progress.isConfirmed) {
        if (draft.crossingId == null) return _landed();
        emit(state.copyWith(leftSolana: true));
        return _followCrossing(draft.crossingId!);
      }
      await Future<void>.delayed(pollEvery);
    }
  }

  Future<void> _followCrossing(String id) async {
    for (var attempt = 0; attempt < 150; attempt++) {
      if (isClosed) return;
      final crossing = (await _wallets.crossing(id)).fold((_) => null, (value) => value);
      if (isClosed) return;
      switch (crossing) {
        case 'delivered':
          return _landed();
        case 'refunded' || 'failed' || 'expired':
          return emit(state.copyWith(stage: WalletSendStage.failed));
      }
      await Future<void>.delayed(crossingEvery);
    }
  }

  void _landed() =>
      emit(state.copyWith(stage: WalletSendStage.done, offersToSave: _nameOf(state.address, state.chain) == null));

  /// Null when it was saved, otherwise what to tell the user.
  Future<String?> saveWallet(String label) async {
    final trimmed = label.trim();
    if (trimmed.isEmpty) return 'Give it a name.';
    if (trimmed.length > 40) return 'Keep the name to 40 characters.';
    final saved = await _wallets.save(label: trimmed, chain: state.chain, address: state.address);
    if (isClosed) return null;
    return saved.fold((failure) => failure.message, (wallet) {
      emit(state.copyWith(offersToSave: false, saved: [wallet, ...state.saved], walletName: () => wallet.label));
      return null;
    });
  }

  void skipSaving() => emit(state.copyWith(offersToSave: false));

  String? _nameOf(String address, WalletChain chain) => state.saved
      .where((wallet) => wallet.chain == chain.code && wallet.address.toLowerCase() == address.toLowerCase())
      .firstOrNull
      ?.label;
}
