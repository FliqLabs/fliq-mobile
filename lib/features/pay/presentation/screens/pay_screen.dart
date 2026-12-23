import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format/money.dart';
import '../../../../core/format/names.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/amount_keypad.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/fliq_screen.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/hero_amount.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../plan/presentation/cubit/plan_cubit.dart';
import '../../domain/entities/dollar_amount.dart';
import '../../domain/entities/dollar_send.dart';
import '../../domain/entities/payee.dart';
import '../cubit/pay_cubit.dart';
import '../widgets/payee_header.dart';
import '../widgets/review_card.dart';

class PayScreen extends StatelessWidget {
  const PayScreen({super.key});

  static const quickAmounts = [500, 1000, 2000];

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PayCubit, PayState>(
      builder: (context, state) => PopScope(
        canPop: state.stage != PayStage.approving,
        child: FliqScreen(
          title: switch (state.stage) {
            PayStage.entering || PayStage.drafting => 'Send',
            PayStage.reviewing || PayStage.approving => 'Confirm',
            PayStage.finished => null,
          },
          showsBack: state.stage != PayStage.finished,
          body: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: switch (state.stage) {
              PayStage.entering || PayStage.drafting => _Amount(state: state),
              PayStage.reviewing || PayStage.approving => _Review(state: state),
              PayStage.finished => _Finished(state: state),
            },
          ),
        ),
      ),
    );
  }
}

String _firstName(Payee payee) => Names.titleCase(payee.name).replaceFirst('@', '').split(' ').first;

class _Amount extends StatelessWidget {
  const _Amount({required this.state});

  final PayState state;

  void _delete(PayCubit cubit) {
    if (state.amount.isEmpty) return;
    cubit.amountChanged(state.amount.substring(0, state.amount.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PayCubit>();
    final available = state.availableCents;
    final value = state.amount.isEmpty ? '0' : state.amount;
    return Column(
      children: [
        PayeeHeader(payee: state.payee),
        const Spacer(),
        Text(
          '${_firstName(state.payee)} receives',
          style: TextStyle(fontSize: 15, color: context.colors.textSecondary),
        ),
        const SizedBox(height: 12),
        HeroAmount(
          symbol: '\$',
          value: value,
          color: state.amount.isEmpty ? context.colors.textDisabled : context.colors.textPrimary,
        ),
        const SizedBox(height: 12),
        Text(
          available == null ? ' ' : 'You have ${Money.dollars(DollarAmount.decimal(available))}',
          style: TextStyle(
            fontSize: 14,
            color: state.isOverBalance ? context.colors.warning : context.colors.textTertiary,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final cents in PayScreen.quickAmounts)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Pressable(
                  onTap: () => cubit.pickAmount(cents),
                  child: Glass(
                    height: 32,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Text(
                      Money.dollars(DollarAmount.decimal(cents)).replaceFirst('.00', ''),
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: context.colors.textPrimary),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const Spacer(),
        AmountKeypad(
          onKey: (key) => cubit.amountChanged('${state.amount}$key'),
          onDelete: () => _delete(cubit),
          onClear: () => cubit.amountChanged(''),
        ),
        const SizedBox(height: 8),
        if (state.error case final error?)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              error,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: context.colors.warning),
            ),
          ),
        PrimaryButton(
          label: 'Review',
          isLoading: state.stage == PayStage.drafting,
          onPressed: state.canReview ? cubit.review : null,
        ),
      ],
    );
  }
}

class _Review extends StatelessWidget {
  const _Review({required this.state});

  final PayState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PayCubit>();
    final isApproving = state.stage == PayStage.approving;
    final draft = state.draft!;
    final (symbol, value) = ReviewCard.receives(draft);
    final isBank = state.payee is BankPayee;
    final fee = ReviewCard.fee(draft);
    final plan = PlanCubit.maybeOf(context) == null ? null : context.watch<PlanCubit>().state.overview;
    final feeNote = plan?.feeNote(draft);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 28),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            PayeeMark(payee: state.payee, size: 20),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                '${Names.titleCase(draft.toName)} receives',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 15, color: context.colors.textSecondary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Center(
          child: HeroAmount(symbol: symbol, value: value),
        ),
        const SizedBox(height: 8),
        Text(
          isBank
              ? 'usually in minutes · can take up to an hour'
              : fee == 'Free'
              ? 'instant · no fee'
              : 'instant · $fee fee',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16, color: context.colors.textSecondary),
        ),
        const SizedBox(height: 32),
        ReviewCard(draft: draft),
        if (feeNote != null)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Text(
              feeNote,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: context.colors.textSecondary),
            ),
          ),
        const Spacer(),
        if (state.error case final error?)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Text(
              error,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: context.colors.warning),
            ),
          ),
        PrimaryButton(label: 'Approve with passkey', icon: 'touchid', isLoading: isApproving, onPressed: cubit.approve),
        const SizedBox(height: 10),
        PrimaryButton(label: 'Change amount', filled: false, onPressed: isApproving ? null : cubit.editAmount),
      ],
    );
  }
}

class _Finished extends StatelessWidget {
  const _Finished({required this.state});

  final PayState state;

  @override
  Widget build(BuildContext context) {
    final failed = state.outcome == DollarSendState.failed;
    final done = state.outcome == DollarSendState.done;
    final draft = state.draft!;
    final name = Names.titleCase(draft.toName);
    return Column(
      children: [
        const Spacer(),
        Stack(
          clipBehavior: Clip.none,
          children: [
            PayeeMark(payee: state.payee, size: 76),
            Positioned(
              right: -2,
              bottom: -2,
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: failed
                      ? context.colors.warning
                      : (done ? context.colors.confirmed : context.colors.surfaceRaised),
                  shape: BoxShape.circle,
                  border: Border.all(color: context.colors.canvas, width: 3),
                ),
                child: FliqIcon(
                  failed ? 'exclamationmark' : (done ? 'checkmark' : 'clock'),
                  size: 14,
                  color: done || failed ? context.colors.canvas : context.colors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        HeroAmount(
          symbol: '\$',
          value: Money.dollars(draft.usd).substring(1),
          color: failed ? context.colors.textTertiary : null,
        ),
        const SizedBox(height: 14),
        Text(
          failed ? "This send didn't go through" : (done ? 'Paid to $name' : 'On its way to $name'),
          style: TextStyle(fontSize: 16, color: context.colors.textSecondary),
        ),
        const SizedBox(height: 4),
        Text(
          failed ? 'Nothing left your balance.' : state.payee.detail.split(' · ').first,
          style: TextStyle(fontSize: 13, color: context.colors.textTertiary),
        ),
        const Spacer(),
        PrimaryButton(label: 'Done', onPressed: () => context.go(Routes.home)),
      ],
    );
  }
}
