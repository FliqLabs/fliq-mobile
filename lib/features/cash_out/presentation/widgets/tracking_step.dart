import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format/money.dart';
import '../../../../core/format/names.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/detail_card.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/hero_amount.dart';
import '../../../../core/widgets/institution_logo.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../pay/domain/entities/dollar_amount.dart';
import '../../domain/entities/cash_out.dart';
import '../../domain/entities/local_money.dart';
import '../../domain/entities/payout_country.dart';
import '../cubit/cash_out_cubit.dart';

/// The cash-out after the passkey: on its way, paid with the bank's reference, back in the balance, or not through.
class TrackingStep extends StatelessWidget {
  const TrackingStep({super.key, required this.state});

  final CashOutState state;

  @override
  Widget build(BuildContext context) => switch (state.cashOut?.phase ?? CashOutPhase.moving) {
    CashOutPhase.moving || CashOutPhase.returning => _Moving(state: state),
    CashOutPhase.paid => _Paid(state: state),
    CashOutPhase.refunded => _Refunded(state: state),
    CashOutPhase.failed => _Failed(state: state),
  };
}

String _symbol(CashOutState state) =>
    state.country.currency == state.quote!.currency ? state.country.symbol : '${state.quote!.currency} ';

String _bank(CashOutState state) => state.payee.bankName;

String _name(CashOutState state) => Names.titleCase(state.quote!.toName);

String _sent(CashOutState state) => DollarAmount.decimal(state.quote!.usdCents);

void _home(BuildContext context) => context.go(Routes.home);

class _Moving extends StatelessWidget {
  const _Moving({required this.state});

  final CashOutState state;

  @override
  Widget build(BuildContext context) {
    final returning = state.cashOut?.phase == CashOutPhase.returning;
    final symbol = _symbol(state);
    return Column(
      children: [
        const Spacer(),
        _Badged(state: state, icon: 'clock', tint: context.colors.surfaceRaised),
        const SizedBox(height: 14),
        HeroAmount(
          symbol: symbol.trim(),
          value: LocalMoney.whole(symbol, state.quote!.receiveHundredths).substring(symbol.length),
        ),
        const SizedBox(height: 14),
        Text(
          returning ? 'Coming back to your balance' : 'On its way to ${_name(state)}',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16, color: context.colors.textSecondary),
        ),
        const SizedBox(height: 4),
        Text(
          returning
              ? "${_bank(state)} couldn't take it. Nothing reached ${_name(state)}."
              : '${_bank(state)} · usually in minutes, can take up to an hour',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: context.colors.textTertiary),
        ),
        const Spacer(),
        Text(
          "You can leave this screen. It's in Activity.",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: context.colors.textTertiary),
        ),
        const SizedBox(height: 12),
        PrimaryButton(label: 'Done', onPressed: () => _home(context)),
      ],
    );
  }
}

class _Paid extends StatelessWidget {
  const _Paid({required this.state});

  final CashOutState state;

  String get _referenceLabel => state.country == PayoutCountry.ng ? 'NIP session' : 'Reference';

  @override
  Widget build(BuildContext context) {
    final quote = state.quote!;
    final symbol = _symbol(state);
    final reference = state.cashOut?.reference;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        Center(
          child: _Badged(state: state, icon: 'checkmark', tint: context.colors.confirmed),
        ),
        const SizedBox(height: 14),
        Center(
          child: HeroAmount(
            symbol: symbol.trim(),
            value: LocalMoney.whole(symbol, quote.receiveHundredths).substring(symbol.length),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          "landed in ${_name(state)}'s ${_bank(state)} account",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, color: context.colors.textSecondary),
        ),
        const SizedBox(height: 24),
        DetailCard(
          rows: [
            DetailRow(label: 'Sent', value: Money.dollars(_sent(state))),
            DetailRow(label: 'Rate after fees', value: '\$1 = ${LocalMoney.rate(symbol, quote.rateE4)}'),
            if (reference != null) DetailRow(label: _referenceLabel, value: reference),
          ],
        ),
        const Spacer(),
        Center(
          child: Pressable(
            onTap: () => _notReceived(context),
            child: SizedBox(
              height: 40,
              child: Center(
                child: Text('Not received yet?', style: TextStyle(fontSize: 14, color: context.colors.textSecondary)),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        PrimaryButton(label: 'Done', onPressed: () => _home(context)),
      ],
    );
  }

  void _notReceived(BuildContext context) {
    final reference = state.cashOut?.reference;
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        backgroundColor: context.colors.sheet,
        builder: (sheet) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Not received yet?',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                Text(
                  '${_bank(state)} confirmed this payout.\nLate credits usually land within the hour and cannot be '
                  'sent twice.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: context.colors.textSecondary, height: 1.4),
                ),
                if (reference != null) ...[
                  const SizedBox(height: 16),
                  _ReferenceRow(
                    label: state.country == PayoutCountry.ng
                        ? 'Give ${_bank(state)} this NIP Session ID'
                        : 'Give ${_bank(state)} this reference',
                    reference: reference,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReferenceRow extends StatefulWidget {
  const _ReferenceRow({required this.label, required this.reference});

  final String label;
  final String reference;

  @override
  State<_ReferenceRow> createState() => _ReferenceRowState();
}

class _ReferenceRowState extends State<_ReferenceRow> {
  var _copied = false;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
    decoration: BoxDecoration(color: context.colors.surface, borderRadius: BorderRadius.circular(16)),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.label, style: TextStyle(fontSize: 13, color: context.colors.textSecondary)),
              const SizedBox(height: 3),
              Text(widget.reference, style: const TextStyle(fontSize: 15, fontFamily: 'monospace')),
            ],
          ),
        ),
        Pressable(
          onTap: () {
            unawaited(Clipboard.setData(ClipboardData(text: widget.reference)));
            setState(() => _copied = true);
          },
          child: SizedBox.square(
            dimension: 40,
            child: FliqIcon(
              _copied ? 'checkmark' : 'doc.on.doc',
              size: 18,
              color: context.colors.textPrimary,
              semanticLabel: _copied ? 'Copied' : 'Copy',
            ),
          ),
        ),
      ],
    ),
  );
}

class _Refunded extends StatelessWidget {
  const _Refunded({required this.state});

  final CashOutState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CashOutCubit>();
    return Column(
      children: [
        const SizedBox(height: 36),
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(color: context.colors.surface, shape: BoxShape.circle),
          child: FliqIcon('arrow.counterclockwise', size: 34, color: context.colors.textPrimary),
        ),
        const SizedBox(height: 16),
        HeroAmount(symbol: '\$', value: Money.dollars(_sent(state)).substring(1)),
        const SizedBox(height: 8),
        Text(
          'is back in your balance.\nWe could not reach ${_bank(state)}. Nothing reached ${_name(state)}.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, color: context.colors.textSecondary, height: 1.4),
        ),
        const Spacer(),
        PrimaryButton(label: 'Get a new quote', onPressed: cubit.tryAgain),
        const SizedBox(height: 6),
        Pressable(
          onTap: () => _home(context),
          child: SizedBox(
            height: 44,
            child: Center(
              child: Text('Keep it in my balance', style: TextStyle(fontSize: 15, color: context.colors.textSecondary)),
            ),
          ),
        ),
      ],
    );
  }
}

class _Failed extends StatelessWidget {
  const _Failed({required this.state});

  final CashOutState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CashOutCubit>();
    return Column(
      children: [
        const Spacer(),
        _Badged(state: state, icon: 'exclamationmark', tint: context.colors.warning),
        const SizedBox(height: 14),
        HeroAmount(symbol: '\$', value: Money.dollars(_sent(state)).substring(1), color: context.colors.textTertiary),
        const SizedBox(height: 14),
        Text("This cash-out didn't go through", style: TextStyle(fontSize: 16, color: context.colors.textSecondary)),
        const SizedBox(height: 4),
        Text(
          'Nothing reached ${_name(state)}. Any dollars that left your balance come back to it.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: context.colors.textTertiary),
        ),
        const Spacer(),
        PrimaryButton(label: 'Try again', onPressed: cubit.tryAgain),
        const SizedBox(height: 10),
        PrimaryButton(label: 'Done', filled: false, onPressed: () => _home(context)),
      ],
    );
  }
}

/// The account's bank with a small state badge.
class _Badged extends StatelessWidget {
  const _Badged({required this.state, required this.icon, required this.tint});

  final CashOutState state;
  final String icon;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    final light = tint != context.colors.surfaceRaised;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        InstitutionLogo(name: state.payee.bankName, logoKey: state.payee.logoKey, size: 76),
        Positioned(
          right: -2,
          bottom: -2,
          child: Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: tint,
              shape: BoxShape.circle,
              border: Border.all(color: context.colors.canvas, width: 3),
            ),
            child: FliqIcon(icon, size: 14, color: light ? context.colors.canvas : context.colors.textPrimary),
          ),
        ),
      ],
    );
  }
}
