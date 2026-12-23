import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_type.dart';
import '../../../../core/widgets/amount_keypad.dart';
import '../../../../core/widgets/detail_card.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/fliq_screen.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/sent_celebration.dart';
import '../../../../core/widgets/swipe_to_send.dart';
import '../../../pay/domain/entities/dollar_amount.dart';
import '../../domain/entities/saved_wallet.dart';
import '../../domain/entities/wallet_chain.dart';
import '../cubit/wallet_send_cubit.dart';

/// Send dollars to a wallet on any network: paste the address, check the network, pick the amount, swipe, watch it
/// land. As the iPhone's WalletSendView.
class WalletSendScreen extends StatelessWidget {
  const WalletSendScreen({super.key});

  static Future<void> open(
    BuildContext context, {
    String address = '',
    SavedWallet? wallet,
    List<SavedWallet> saved = const [],
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => page(address: address, wallet: wallet, saved: saved)),
  );

  /// The screen with its cubit, for a route or a push. [address] is a pasted address, [wallet] a saved one.
  static Widget page({String address = '', SavedWallet? wallet, List<SavedWallet> saved = const []}) => BlocProvider(
    create: (_) => WalletSendCubit(
      sends: getIt(),
      wallets: getIt(),
      balances: getIt(),
      signer: getIt(),
      address: wallet?.address ?? address,
      chain: wallet?.network,
      saved: saved,
    )..load(),
    child: const WalletSendScreen(),
  );

  @override
  Widget build(BuildContext context) => BlocBuilder<WalletSendCubit, WalletSendState>(
    builder: (context, state) {
      final cubit = context.read<WalletSendCubit>();
      return PopScope(
        canPop:
            state.stage == WalletSendStage.address ||
            state.stage == WalletSendStage.done ||
            state.stage == WalletSendStage.failed,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && state.stage == WalletSendStage.amount && !state.isWorking) cubit.backToAddress();
        },
        child: FliqScreen(
          showsBack: state.stage == WalletSendStage.address || state.stage == WalletSendStage.amount,
          actions: [
            if (state.stage == WalletSendStage.done)
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  'Done',
                  style: TextStyle(fontWeight: FontWeight.w600, color: context.colors.textPrimary),
                ),
              ),
          ],
          body: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: switch (state.stage) {
              WalletSendStage.address => const _AddressStep(),
              WalletSendStage.amount => const _AmountStep(),
              WalletSendStage.done => const _DoneStep(),
              WalletSendStage.sending || WalletSendStage.failed => const _WorkingStep(),
            },
          ),
        ),
      );
    },
  );
}

class _ChainLogo extends StatelessWidget {
  const _ChainLogo(this.chain, {this.size = 18});

  final WalletChain chain;
  final double size;

  @override
  Widget build(BuildContext context) => ClipOval(
    child: Image.asset(chain.logo, width: size, height: size),
  );
}

class _AddressStep extends StatefulWidget {
  const _AddressStep();

  @override
  State<_AddressStep> createState() => _AddressStepState();
}

class _AddressStepState extends State<_AddressStep> {
  late final _address = TextEditingController(text: context.read<WalletSendCubit>().state.address);

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text?.trim();
    if (text == null || !mounted) return;
    _address.text = text;
    context.read<WalletSendCubit>().paste(text);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<WalletSendCubit>();
    final state = context.watch<WalletSendCubit>().state;
    final saved = state.saved.where((wallet) => wallet.network != null).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.only(top: 4),
            children: [
              const _Header(),
              const SizedBox(height: 14),
              Text('Wallet address', style: TextStyle(fontSize: 14, color: context.colors.textSecondary)),
              const SizedBox(height: 8),
              Glass(
                radius: 16,
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _address,
                        minLines: 1,
                        maxLines: 3,
                        autocorrect: false,
                        onChanged: cubit.addressChanged,
                        cursorColor: context.colors.textPrimary,
                        style: TextStyle(
                          fontSize: 16,
                          fontFeatures: AppType.tabular,
                          color: context.colors.textPrimary,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Paste any wallet address',
                          hintStyle: TextStyle(fontSize: 16, color: context.colors.textTertiary),
                          filled: false,
                          isCollapsed: true,
                          contentPadding: EdgeInsets.zero,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    if (state.address.isEmpty)
                      Pressable(
                        scale: 0.95,
                        onTap: _paste,
                        child: Glass(
                          height: 34,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              FliqIcon('doc.on.clipboard', size: 15, color: context.colors.textPrimary),
                              const SizedBox(width: 6),
                              Text(
                                'Paste',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: context.colors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      Pressable(
                        onTap: () {
                          _address.clear();
                          cubit.addressChanged('');
                        },
                        child: FliqIcon(
                          'xmark.circle.fill',
                          size: 18,
                          color: context.colors.textTertiary,
                          semanticLabel: 'Clear address',
                        ),
                      ),
                  ],
                ),
              ),
              if (state.addressProblem case final problem? when problem.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(problem, style: TextStyle(fontSize: 13, color: context.colors.warning)),
                ),
              const SizedBox(height: 14),
              if (state.needsNetworkChoice) ...[
                Text('Which network is it on?', style: TextStyle(fontSize: 14, color: context.colors.textSecondary)),
                const SizedBox(height: 8),
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: WalletChain.evm.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final chain = WalletChain.evm[index];
                      final selected = chain == state.chain;
                      return Pressable(
                        scale: 0.95,
                        onTap: () => cubit.chooseChain(chain),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          alignment: Alignment.center,
                          decoration: ShapeDecoration(
                            color: selected ? context.colors.textPrimary : context.colors.surface,
                            shape: const StadiumBorder(),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _ChainLogo(chain),
                              const SizedBox(width: 6),
                              Text(
                                chain.label,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: selected ? context.colors.onInverse : context.colors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),
              ] else if (state.address.isNotEmpty && state.addressProblem == null) ...[
                Row(
                  children: [
                    _ChainLogo(state.chain),
                    const SizedBox(width: 8),
                    Text(
                      '${state.chain.label} address',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: context.colors.textPrimary),
                    ),
                    const SizedBox(width: 8),
                    FliqIcon('checkmark.circle.fill', size: 14, color: context.colors.confirmed),
                  ],
                ),
                const SizedBox(height: 14),
              ],
              if (state.address.isEmpty && saved.isNotEmpty) ...[
                Text('Saved', style: TextStyle(fontSize: 14, color: context.colors.textSecondary)),
                const SizedBox(height: 8),
                Glass(
                  radius: 16,
                  child: Column(
                    children: [
                      for (final wallet in saved) _WalletPick(wallet: wallet, onTap: () => cubit.pick(wallet)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],
              _Note(
                state.chain.isCrossing
                    ? 'Arrives on ${state.chain.label} as ${state.chain.token.toUpperCase()}. Check the address and '
                          "network: money sent to the wrong one can't be brought back."
                    : "fliq pays the network fee. Check the address: money sent to the wrong wallet can't be brought "
                          'back.',
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        PrimaryButton(label: 'Continue', onPressed: state.canContinue ? cubit.toAmount : null),
      ],
    );
  }
}

class _WalletPick extends StatelessWidget {
  const _WalletPick({required this.wallet, required this.onTap});

  final SavedWallet wallet;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    scale: 0.98,
    onTap: onTap,
    child: SizedBox(
      height: 60,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(
          children: [
            _ChainLogo(wallet.network!, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    wallet.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: context.colors.textPrimary),
                  ),
                  const SizedBox(height: 2),
                  Text(wallet.shortAddress, style: TextStyle(fontSize: 13, color: context.colors.textSecondary)),
                ],
              ),
            ),
            FliqIcon('chevron.right', size: 13, color: context.colors.textTertiary),
          ],
        ),
      ),
    ),
  );
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) => Glass(
    radius: 24,
    padding: const EdgeInsets.all(18),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Send to a wallet',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: context.colors.textPrimary),
              ),
              const SizedBox(height: 6),
              Text(
                'Any network: Solana, Base, Arbitrum, Polygon, Ethereum, BNB Chain or Tron.',
                style: TextStyle(fontSize: 14, color: context.colors.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(width: 14),
        Container(
          width: 46,
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: context.colors.confirmed, shape: BoxShape.circle),
          child: const FliqIcon('arrow.up.right', size: 22, color: Colors.black),
        ),
      ],
    ),
  );
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      FliqIcon('info.circle', size: 15, color: context.colors.textSecondary),
      const SizedBox(width: 10),
      Expanded(
        child: Text(text, style: TextStyle(fontSize: 13, color: context.colors.textSecondary)),
      ),
    ],
  );
}

class _AmountStep extends StatelessWidget {
  const _AmountStep();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<WalletSendCubit>();
    final state = context.watch<WalletSendCubit>().state;
    final amount = '\$${state.amount.isEmpty ? '0' : state.amount}';
    final color = state.amount.isEmpty
        ? context.colors.textTertiary
        : state.isOverBalance
        ? context.colors.warning
        : context.colors.textPrimary;
    final dollars = DollarAmount.decimal(state.cents);
    final token = state.chain.token.toUpperCase();
    final theyGet = !state.hasAmount
        ? r'$0'
        : state.chain.isCrossing
        ? 'About $dollars $token'
        : '\$$dollars $token';
    final title = state.isOverBalance
        ? 'More than your balance'
        : state.hasAmount
        ? 'Swipe to send \$$dollars'
        : 'Enter an amount';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 4),
        Pressable(
          scale: 0.96,
          onTap: state.isWorking ? null : cubit.backToAddress,
          child: Glass(
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ChainLogo(state.chain, size: 16),
                const SizedBox(width: 8),
                Text(
                  'To ${state.shortAddress}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    fontFeatures: AppType.tabular,
                    color: context.colors.textPrimary,
                  ),
                ),
                const SizedBox(width: 8),
                FliqIcon('pencil', size: 12, color: context.colors.textTertiary),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text('You send', style: TextStyle(fontSize: 14, color: context.colors.textSecondary)),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            amount,
            style: TextStyle(
              fontSize: 46,
              fontWeight: FontWeight.w700,
              color: color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Text(
                state.balanceCents == null
                    ? 'Checking your balance'
                    : 'Balance \$${DollarAmount.decimal(state.balanceCents!)}',
                style: TextStyle(fontSize: 14, color: context.colors.textSecondary),
              ),
            ),
            Pressable(
              scale: 0.96,
              onTap: state.balanceCents == null ? null : cubit.sendAll,
              child: Glass(
                height: 32,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'Send all',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: context.colors.textPrimary),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        DetailCard(
          rows: [
            DetailRow(label: 'Network', value: state.chain.label),
            DetailRow(label: 'They get', value: theyGet),
            DetailRow(
              label: state.chain.isCrossing ? 'Arrives in' : 'Network fee',
              value: state.chain.isCrossing ? state.chain.eta : 'Paid by fliq',
            ),
          ],
        ),
        if (state.minimumNote case final note?)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Text(note, style: TextStyle(fontSize: 13, color: context.colors.warning)),
          ),
        if (state.problem case final problem?)
          Container(
            margin: const EdgeInsets.only(top: 14),
            padding: const EdgeInsets.all(14),
            width: double.infinity,
            decoration: BoxDecoration(
              color: context.colors.warning.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FliqIcon('exclamationmark.circle', size: 16, color: context.colors.warning),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(problem, style: TextStyle(fontSize: 14, color: context.colors.textSecondary)),
                ),
              ],
            ),
          ),
        const Spacer(),
        AmountKeypad(onKey: (key) => cubit.type('${state.amount}$key'), onDelete: cubit.delete, onClear: cubit.clear),
        const SizedBox(height: 14),
        SwipeToSend(
          title: title,
          workingTitle: state.approved ? 'Sending' : 'Approving',
          isWorking: state.isWorking,
          isEnabled: state.hasAmount && !state.isOverBalance && !state.isBelowMinimum,
          onSlid: () => unawaited(cubit.send()),
        ),
      ],
    );
  }
}

String _amountWords(WalletSendState state) =>
    state.hasAmount ? '\$${DollarAmount.decimal(state.cents)}' : 'Your dollars';

String _statusDetail(WalletSendState state) => switch (state.stage) {
  WalletSendStage.done =>
    state.receives != null
        ? '${state.receives} ${state.receivesToken} is in ${state.shortAddress} on ${state.chain.label}.'
        : "It's in ${state.shortAddress} now.",
  WalletSendStage.failed =>
    state.leftSolana
        ? "The network couldn't take it, so it's coming back to your balance."
        : 'Nothing left your balance. Try again in a moment.',
  _ => 'To ${state.shortAddress} on ${state.chain.label}. Usually ${state.chain.eta}.',
};

/// Landed: the coin wears the network it went to, the amount counts up, the details sharpen in.
class _DoneStep extends StatelessWidget {
  const _DoneStep();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<WalletSendCubit>().state;
    final dollars = DollarAmount.decimal(state.cents);
    final token = state.chain.token.toUpperCase();
    final theyGot = state.receives != null
        ? '${state.receives} ${state.receivesToken}'
        : state.chain.isCrossing
        ? 'About $dollars $token'
        : '\$$dollars $token';
    return Column(
      children: [
        const Spacer(),
        SentCelebration(
          cents: state.cents,
          badge: _ChainLogo(state.chain, size: 26),
          caption: _statusDetail(state),
          details: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Glass(
              radius: 20,
              child: Column(
                children: [
                  _DoneRow('To', state.walletName ?? state.shortAddress),
                  _DoneRow('Network', state.chain.label),
                  _DoneRow('They got', theyGot, isLast: true),
                ],
              ),
            ),
          ),
          animated: !(MediaQuery.maybeDisableAnimationsOf(context) ?? false),
        ),
        const Spacer(),
        if (state.offersToSave) const _SaveOffer(),
      ],
    );
  }
}

class _DoneRow extends StatelessWidget {
  const _DoneRow(this.title, this.value, {this.isLast = false});

  final String title;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) => Container(
    height: 48,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    foregroundDecoration: isLast
        ? null
        : BoxDecoration(
            border: Border(bottom: BorderSide(color: context.colors.wash(0.08))),
          ),
    child: Row(
      children: [
        Text(title, style: TextStyle(fontSize: 15, color: context.colors.textSecondary)),
        const Spacer(),
        Text(
          value,
          maxLines: 1,
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: context.colors.textPrimary),
        ),
      ],
    ),
  );
}

class _WorkingStep extends StatelessWidget {
  const _WorkingStep();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<WalletSendCubit>().state;
    final failed = state.stage == WalletSendStage.failed;
    final tint = failed ? context.colors.warning : context.colors.textPrimary;
    return Column(
      children: [
        const Spacer(),
        Container(
          width: 96,
          height: 96,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: tint.withValues(alpha: 0.15), shape: BoxShape.circle),
          child: failed
              ? FliqIcon('exclamationmark', size: 40, color: tint)
              : SizedBox.square(
                  dimension: 32,
                  child: CircularProgressIndicator(strokeWidth: 3, color: context.colors.textPrimary),
                ),
        ),
        const SizedBox(height: 18),
        Text(
          failed ? "It didn't go through" : 'Sending ${_amountWords(state)}',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: context.colors.textPrimary),
        ),
        const SizedBox(height: 6),
        Text(
          _statusDetail(state),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, color: context.colors.textSecondary),
        ),
        const SizedBox(height: 18),
        Opacity(
          opacity: failed ? 0.5 : 1,
          child: Glass(
            radius: 24,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _Step('Approved with your passkey', done: true),
                if (state.chain.isCrossing) ...[
                  _Step('Left your balance', done: state.leftSolana, active: !failed && !state.leftSolana),
                  _Step('Crossing to ${state.chain.label}', done: false, active: !failed && state.leftSolana),
                ] else
                  _Step('On its way on Solana', done: false, active: !failed),
                const _Step('In their wallet', done: false),
              ],
            ),
          ),
        ),
        const Spacer(),
        PrimaryButton(label: 'Done', filled: false, onPressed: () => Navigator.of(context).pop()),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step(this.title, {required this.done, this.active = false});

  final String title;
  final bool done;
  final bool active;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        SizedBox.square(
          dimension: 22,
          child: Center(
            child: done
                ? FliqIcon('checkmark.circle.fill', size: 20, color: context.colors.confirmed)
                : active
                ? SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: context.colors.textPrimary),
                  )
                : Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: context.colors.wash(0.25), width: 1.5),
                    ),
                  ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: TextStyle(
            fontSize: 15,
            fontWeight: active ? FontWeight.w600 : FontWeight.w400,
            color: done || active ? context.colors.textPrimary : context.colors.textTertiary,
          ),
        ),
      ],
    ),
  );
}

/// Cash App and Revolut offer to keep a new recipient right after the first send.
class _SaveOffer extends StatefulWidget {
  const _SaveOffer();

  @override
  State<_SaveOffer> createState() => _SaveOfferState();
}

class _SaveOfferState extends State<_SaveOffer> {
  final _label = TextEditingController();
  String? _problem;
  var _isSaving = false;

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    final problem = await context.read<WalletSendCubit>().saveWallet(_label.text);
    if (!mounted) return;
    setState(() {
      _isSaving = false;
      _problem = problem;
    });
  }

  @override
  Widget build(BuildContext context) => Glass(
    radius: 16,
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Save this wallet for next time?',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: context.colors.textPrimary),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Glass(
                radius: 12,
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: TextField(
                  controller: _label,
                  onChanged: (_) => setState(() {}),
                  style: TextStyle(fontSize: 16, color: context.colors.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'Name, like My Base wallet',
                    hintStyle: TextStyle(fontSize: 16, color: context.colors.textTertiary),
                    filled: false,
                    isCollapsed: true,
                    contentPadding: EdgeInsets.zero,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Pressable(
              onTap: _isSaving || _label.text.trim().isEmpty ? null : _save,
              child: Glass(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text(
                  _isSaving ? 'Saving' : 'Save',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: context.colors.textPrimary),
                ),
              ),
            ),
          ],
        ),
        if (_problem case final problem? when problem.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(problem, style: TextStyle(fontSize: 13, color: context.colors.warning)),
          ),
        const SizedBox(height: 10),
        Pressable(
          onTap: context.read<WalletSendCubit>().skipSaving,
          child: Text('Not now', style: TextStyle(fontSize: 14, color: context.colors.textSecondary)),
        ),
      ],
    ),
  );
}
