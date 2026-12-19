import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format/money.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_type.dart';
import '../../../../core/widgets/amount_keypad.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/fliq_screen.dart';
import '../../../../core/widgets/hero_amount.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/soft_card.dart';
import '../../../identity/presentation/widgets/identity_form.dart';
import '../../domain/entities/bank_top_up.dart';
import '../cubit/add_money_cubit.dart';
import '../widgets/copy_rows.dart';
import '../widgets/pay_by_countdown.dart';
import '../widgets/step_bar.dart';

class AddMoneyScreen extends StatelessWidget {
  const AddMoneyScreen({super.key});

  static int reached(AddMoneyState state) => switch (state.stage) {
    AddMoneyStage.amount || AddMoneyStage.identity => 0,
    AddMoneyStage.paying => state.topUp?.state == TopUpState.paidIn ? 2 : 1,
    AddMoneyStage.finished => 2,
  };

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AddMoneyCubit, AddMoneyState>(
      builder: (context, state) => PopScope(
        canPop: state.stage != AddMoneyStage.identity,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) context.read<AddMoneyCubit>().backToAmount();
        },
        child: FliqScreen(
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: switch (state.stage) {
              AddMoneyStage.amount => _Amount(state: state),
              AddMoneyStage.identity => IdentityForm(
                onSubmit: context.read<AddMoneyCubit>().submitIdentity,
                isLoading: state.isBusy,
                error: state.error,
              ),
              AddMoneyStage.paying => _Scrolling(
                state: state,
                child: _Paying(topUp: state.topUp!),
              ),
              AddMoneyStage.finished => _Scrolling(
                state: state,
                child: _Finished(topUp: state.topUp!),
              ),
            },
          ),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading({required this.reached});

  final int reached;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 8),
      Text('Add money · Nigeria', style: TextStyle(fontSize: 15, color: context.colors.textSecondary)),
      const SizedBox(height: 6),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          'Add money by bank transfer',
          maxLines: 1,
          style: TextStyle(fontSize: 32, letterSpacing: -0.8, color: context.colors.textPrimary),
        ),
      ),
      const SizedBox(height: 24),
      StepBar(reached: reached),
      const SizedBox(height: 24),
    ],
  );
}

class _Scrolling extends StatelessWidget {
  const _Scrolling({required this.state, required this.child});

  final AddMoneyState state;
  final Widget child;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.only(bottom: 24),
    children: [
      _Heading(reached: AddMoneyScreen.reached(state)),
      child,
    ],
  );
}

class _Amount extends StatelessWidget {
  const _Amount({required this.state});

  static const presets = [5000, 10000, 20000, 50000];

  final AddMoneyState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AddMoneyCubit>();
    final naira = state.naira;
    final note = state.error ?? state.amountProblem;
    return Column(
      children: [
        Expanded(
          child: ListView(
            children: [
              _Heading(reached: AddMoneyScreen.reached(state)),
              SoftCard(
                children: [
                  Text('Amount in naira', style: TextStyle(fontSize: 15, color: context.colors.textSecondary)),
                  const SizedBox(height: 12),
                  HeroAmount(
                    symbol: '₦',
                    value: naira == null ? '0' : Money.naira(naira.toDouble()).substring(1),
                    size: 52,
                    color: naira == null ? context.colors.textDisabled : null,
                  ),
                  if (note != null) ...[
                    const SizedBox(height: 8),
                    Text(note, style: TextStyle(fontSize: 14, color: context.colors.warning)),
                  ],
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      for (final (index, preset) in presets.indexed) ...[
                        if (index > 0) const SizedBox(width: 8),
                        Expanded(
                          child: _PresetChip(
                            title: '₦${preset ~/ 1000}k',
                            picked: naira == preset,
                            onTap: () => cubit.pickAmount(preset),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 22),
                  PrimaryButton(
                    label: state.isBusy ? 'Getting bank details' : 'Get bank details',
                    isLoading: state.isBusy,
                    onPressed: state.canContinue ? cubit.start : null,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Next you get a bank account for this deposit. Pay into it from any Nigerian bank app. '
                    'Up to ₦50,000 at a time.',
                    style: AppType.body(context),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AmountKeypad(
          allowsDecimal: false,
          onKey: (key) => cubit.amountChanged('${state.amount}$key'),
          onDelete: () {
            if (state.amount.isNotEmpty) cubit.amountChanged(state.amount.substring(0, state.amount.length - 1));
          },
          onClear: () => cubit.amountChanged(''),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({required this.title, required this.picked, required this.onTap});

  final String title;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      height: 44,
      alignment: Alignment.center,
      decoration: ShapeDecoration(
        color: picked ? context.colors.inverse : context.colors.softInset,
        shape: const StadiumBorder(),
      ),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          fontFeatures: AppType.tabular,
          color: picked ? context.colors.onInverse : context.colors.textPrimary,
        ),
      ),
    ),
  );
}

class _Paying extends StatelessWidget {
  const _Paying({required this.topUp});

  final BankTopUp topUp;

  @override
  Widget build(BuildContext context) {
    final naira = Money.naira(double.tryParse(topUp.naira) ?? 0);
    final received = topUp.state == TopUpState.paidIn;
    return SoftCard(
      children: [
        Row(
          children: [
            FliqIcon(
              received ? 'checkmark.circle' : 'clock',
              size: 18,
              color: received ? context.colors.confirmed : context.colors.textSecondary,
            ),
            const SizedBox(width: 10),
            Text(
              received ? 'Payment received' : 'Waiting for your transfer',
              style: TextStyle(fontSize: 15, color: context.colors.textSecondary),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Text('Transfer exactly', style: TextStyle(fontSize: 15, color: context.colors.textSecondary)),
        const SizedBox(height: 2),
        Text(naira, style: const TextStyle(fontSize: 46, letterSpacing: -1.2, fontFeatures: AppType.tabular)),
        const SizedBox(height: 18),
        InsetGroup(
          children: [
            CopyRow(label: 'Amount', value: naira, copy: topUp.naira),
            CopyRow(label: 'Bank', value: topUp.bankName),
            CopyRow(label: 'Account number', value: topUp.accountNumber),
            CopyRow(label: 'Account name', value: topUp.accountName),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          'You get about ${Money.dollars(topUp.usd)} in your balance.',
          style: TextStyle(fontSize: 15, color: context.colors.textPrimary, fontFeatures: AppType.tabular),
        ),
        const SizedBox(height: 10),
        Text(
          'Send from your own bank app, for exactly this amount. These details are for this deposit only.',
          style: AppType.body(context),
        ),
        if (!received) ...[const SizedBox(height: 10), PayByCountdown(payBy: topUp.payBy)],
        const SizedBox(height: 22),
        PrimaryButton(label: received ? 'Done' : "I've sent the money", onPressed: () => context.go(Routes.home)),
        const SizedBox(height: 14),
        Text(
          received
              ? 'Your dollars are on the way. You can leave this screen.'
              : 'Tap once your bank app shows the transfer as sent. We add it as soon as it lands.',
          style: AppType.body(context),
        ),
      ],
    );
  }
}

class _Finished extends StatelessWidget {
  const _Finished({required this.topUp});

  final BankTopUp topUp;

  @override
  Widget build(BuildContext context) {
    final delivered = topUp.state == TopUpState.delivered;
    final (title, detail) = switch (topUp.state) {
      TopUpState.delivered => ('Added to your balance', null),
      TopUpState.refunded => ('Money sent back', 'We returned your naira to your bank account.'),
      TopUpState.expired => ('This account expired', 'Nothing was paid in. Start again when you are ready.'),
      _ => ("This top-up didn't go through", 'If you paid, it will be sent back to your bank account.'),
    };
    return SoftCard(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: delivered ? context.colors.confirmed : context.colors.warning,
            shape: BoxShape.circle,
          ),
          child: FliqIcon(
            delivered ? 'checkmark' : 'exclamationmark',
            size: 22,
            color: context.colors.canvas,
          ),
        ),
        const SizedBox(height: 18),
        Text(title, style: TextStyle(fontSize: 15, color: context.colors.textSecondary)),
        const SizedBox(height: 2),
        Text(
          delivered ? Money.dollars(topUp.usd) : Money.naira(double.tryParse(topUp.naira) ?? 0),
          style: const TextStyle(fontSize: 46, letterSpacing: -1.2, fontFeatures: AppType.tabular),
        ),
        if (detail != null) ...[const SizedBox(height: 10), Text(detail, style: AppType.body(context))],
        const SizedBox(height: 18),
        InsetGroup(
          children: [
            SummaryRow(label: 'You paid', value: Money.naira(double.tryParse(topUp.naira) ?? 0)),
            const SummaryRow(label: 'Through', value: 'Bank transfer'),
          ],
        ),
        const SizedBox(height: 22),
        PrimaryButton(label: 'Done', onPressed: () => context.go(Routes.home)),
      ],
    );
  }
}
