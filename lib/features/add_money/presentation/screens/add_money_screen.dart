import 'dart:async';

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
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../identity/presentation/widgets/identity_fields.dart';
import '../../../identity/presentation/widgets/verify_identity_sheet.dart';
import '../../domain/entities/bank_top_up.dart';
import '../cubit/add_money_cubit.dart';
import '../widgets/own_bank_sheet.dart';
import '../widgets/top_up_paying_view.dart';

/// Add naira: from any Nigerian bank into the dollar balance, as the iPhone's NairaTopUpView.
class AddMoneyScreen extends StatelessWidget {
  const AddMoneyScreen({super.key});

  static void done(BuildContext context) => context.canPop() ? context.pop() : context.go(Routes.home);

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AddMoneyCubit, AddMoneyState>(
      builder: (context, state) => PopScope(
        canPop: state.stage != AddMoneyStage.identity,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) context.read<AddMoneyCubit>().backToAmount();
        },
        child: FliqScreen(
          title: 'Add naira',
          body: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: switch (state.stage) {
              AddMoneyStage.amount => _Amount(state: state),
              AddMoneyStage.identity => _IdentityForm(state: state),
              AddMoneyStage.paying => TopUpPayingView(
                topUp: state.topUp!,
                requested: state.naira,
                payerName: state.verifiedName,
                onDone: () => done(context),
              ),
              AddMoneyStage.finished => _Finished(topUp: state.topUp!),
            },
          ),
        ),
      ),
    );
  }
}

class _Amount extends StatelessWidget {
  const _Amount({required this.state});

  final AddMoneyState state;

  static String chip(int value) => value >= 1000000 ? '₦${value ~/ 1000000}m' : '₦${value ~/ 1000}k';

  Future<void> _next(BuildContext context) async {
    final cubit = context.read<AddMoneyCubit>();
    if (state.ownBank == null) {
      if (await OwnBankSheet.show(context)) await cubit.load();
      return;
    }
    if (!state.needsIdentity) return cubit.start();
    await VerifyIdentitySheet.show(context, save: cubit.saveIdentity, onSaved: cubit.identitySaved);
    if (!cubit.state.needsIdentity) await cubit.start();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final cubit = context.read<AddMoneyCubit>();
    final amountColor = state.amount.isEmpty
        ? c.textTertiary
        : state.isOverLimit
        ? c.warning
        : c.textPrimary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(top: 4),
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  'From any Nigerian bank, into your balance as dollars.',
                  maxLines: 1,
                  style: TextStyle(fontSize: 14, color: c.textSecondary),
                ),
              ),
              const SizedBox(height: 14),
              Text('You send', style: TextStyle(fontSize: 14, color: c.textSecondary)),
              const SizedBox(height: 2),
              SizedBox(
                height: 54,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '₦${state.amount.isEmpty ? '0' : Money.grouped(state.typed)}',
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 46,
                      fontWeight: FontWeight.w700,
                      color: amountColor,
                      fontFeatures: AppType.tabular,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  for (final (index, value) in AddMoneyState.quickAmounts.indexed) ...[
                    if (index > 0) const SizedBox(width: 8),
                    Expanded(
                      child: Semantics(
                        button: true,
                        label: Money.naira(value.toDouble()),
                        excludeSemantics: true,
                        child: Pressable(
                          scale: 0.96,
                          onTap: () => cubit.pickAmount(value),
                          child: Container(
                            height: 36,
                            alignment: Alignment.center,
                            decoration: ShapeDecoration(
                              color: state.typed == value ? c.wash(0.18) : c.surface,
                              shape: const StadiumBorder(),
                            ),
                            child: Text(
                              chip(value),
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.textPrimary),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              _Details(
                rows: [
                  ('You get', Text(state.youGet)),
                  (
                    'One top-up',
                    Text(
                      state.isOverLimit ? 'Over ₦5,000,000' : 'Up to ₦5,000,000',
                      style: TextStyle(color: state.isOverLimit ? c.warning : c.textPrimary),
                    ),
                  ),
                  ('Identity', Text(state.needsIdentity ? 'Asked once, next' : 'Verified')),
                  (
                    'Refunds to',
                    switch (state.ownBank) {
                      final own? => Text('${own.bankName} •••${own.last4}'),
                      null => Pressable(
                        onTap: () async {
                          if (await OwnBankSheet.show(context)) await cubit.load();
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FliqIcon('plus', size: 16, color: _link(c)),
                            const SizedBox(width: 6),
                            Text(
                              'Add your bank',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: _link(c)),
                            ),
                          ],
                        ),
                      ),
                    },
                  ),
                ],
              ),
              if (state.error case final note?) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: c.warning.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FliqIcon('exclamationmark.circle', size: 16, color: c.warning),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(note, style: TextStyle(fontSize: 14, color: c.textSecondary)),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        AmountKeypad(
          allowsDecimal: false,
          onKey: (key) => cubit.amountChanged('${state.amount}$key'),
          onDelete: () {
            if (state.amount.isNotEmpty) cubit.amountChanged(state.amount.substring(0, state.amount.length - 1));
          },
          onClear: () => cubit.amountChanged(''),
        ),
        const SizedBox(height: 8),
        PrimaryButton(
          label: state.buttonTitle,
          isLoading: state.isBusy,
          onPressed: state.naira == null ? null : () => unawaited(_next(context)),
        ),
      ],
    );
  }
}

/// The iPhone's DetailCard: label on the left, the value on the right, a line between rows.
class _Details extends StatelessWidget {
  const _Details({required this.rows});

  final List<(String, Widget)> rows;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Glass(
      radius: 16,
      child: Column(
        children: [
          for (final (index, (label, value)) in rows.indexed)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              decoration: BoxDecoration(
                border: index == rows.length - 1 ? null : Border(bottom: BorderSide(color: c.rowDivider)),
              ),
              child: Row(
                children: [
                  Text(label, style: TextStyle(fontSize: 15, color: c.textSecondary)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: DefaultTextStyle.merge(
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: c.textPrimary,
                          fontFeatures: AppType.tabular,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        child: value,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Asked once, before the first naira top-up, when the partner asks for it on the way. Use the name on the bank
/// account.
class _IdentityForm extends StatelessWidget {
  const _IdentityForm({required this.state});

  final AddMoneyState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AddMoneyCubit>();
    final identity = state.identity!;
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        const SizedBox(height: 16),
        const Text('Confirm who you are', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
        const SizedBox(height: 14),
        Text(
          'Needed once to pay in naira. Use the name on your bank account.',
          style: TextStyle(fontSize: 14, color: context.colors.textSecondary),
        ),
        const SizedBox(height: 14),
        IdentityFields(identity: identity, onChanged: cubit.identityChanged),
        if (state.error case final problem?) ...[
          const SizedBox(height: 14),
          Text(problem, style: TextStyle(fontSize: 14, color: context.colors.warning)),
        ],
        const SizedBox(height: 22),
        PrimaryButton(
          label: 'Continue',
          isLoading: state.isBusy,
          onPressed: identity.isComplete ? () => unawaited(cubit.confirmIdentity()) : null,
        ),
        const SizedBox(height: 14),
        PrimaryButton(label: 'Change amount', filled: false, onPressed: cubit.backToAmount),
      ],
    );
  }
}

class _Finished extends StatelessWidget {
  const _Finished({required this.topUp});

  final BankTopUp topUp;

  static (String, String) words(BankTopUp topUp) => switch (topUp.state) {
    TopUpState.delivered => ('${Money.dollars(topUp.usd)} added', 'It is in your balance now.'),
    TopUpState.refunded => (
      'Your naira was sent back',
      'It went back to the account you paid from. Top-ups are only accepted from a bank account in your own name, '
          'for the exact amount shown. Try again from one of yours.',
    ),
    TopUpState.expired => ('This account expired', 'Nothing was paid in. Start again when you are ready.'),
    _ => ("This top-up didn't go through", 'If you paid, it will be sent back to your bank account.'),
  };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final delivered = topUp.state == TopUpState.delivered;
    final (title, detail) = words(topUp);
    return Column(
      children: [
        const Spacer(),
        FliqIcon(
          delivered ? 'checkmark.circle.fill' : 'exclamationmark.circle',
          size: 56,
          color: delivered ? c.confirmed : c.warning,
        ),
        const SizedBox(height: 12),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        Text(
          detail,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, color: c.textSecondary),
        ),
        const Spacer(),
        PrimaryButton(label: 'Done', onPressed: () => AddMoneyScreen.done(context)),
      ],
    );
  }
}

/// The iPhone's Theme.link: a quiet blue for an action inside a row.
Color _link(FliqColors c) => c.isDark ? const Color(0xFF8FB4FF) : const Color(0xFF2F6BE0);
