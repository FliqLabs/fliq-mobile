import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format/money.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/ground.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../domain/entities/dollar_amount.dart';
import '../../domain/entities/dollar_send.dart';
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
        child: Scaffold(
          appBar: AppBar(automaticallyImplyLeading: state.stage != PayStage.finished),
          extendBodyBehindAppBar: true,
          body: Ground(
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: switch (state.stage) {
                  PayStage.entering || PayStage.drafting => _Amount(state: state),
                  PayStage.reviewing || PayStage.approving => _Review(state: state),
                  PayStage.finished => _Finished(state: state),
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Amount extends StatefulWidget {
  const _Amount({required this.state});

  final PayState state;

  @override
  State<_Amount> createState() => _AmountState();
}

class _AmountState extends State<_Amount> {
  late final _amount = TextEditingController(text: widget.state.amount);

  @override
  void didUpdateWidget(_Amount old) {
    super.didUpdateWidget(old);
    if (widget.state.amount != _amount.text) {
      _amount.value = TextEditingValue(
        text: widget.state.amount,
        selection: TextSelection.collapsed(offset: widget.state.amount.length),
      );
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PayCubit>();
    final state = widget.state;
    final available = state.availableCents;
    return Column(
      children: [
        PayeeHeader(payee: state.payee),
        const Spacer(),
        TextField(
          autofocus: true,
          textAlign: TextAlign.center,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: cubit.amountChanged,
          controller: _amount,
          style: const TextStyle(fontSize: 56, fontWeight: FontWeight.w300),
          decoration: const InputDecoration(hintText: '\$0', prefixText: '\$', filled: false, border: InputBorder.none),
        ),
        Text(
          available == null ? ' ' : 'You have ${Money.dollars(DollarAmount.decimal(available))}',
          style: TextStyle(fontSize: 13, color: state.isOverBalance ? AppColors.warning : AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          children: [
            for (final cents in PayScreen.quickAmounts)
              ActionChip(
                label: Text(Money.dollars(DollarAmount.decimal(cents))),
                onPressed: () => cubit.pickAmount(cents),
                backgroundColor: AppColors.surfaceRaised,
                side: BorderSide.none,
                shape: const StadiumBorder(),
              ),
          ],
        ),
        if (state.error case final error?)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(error, style: const TextStyle(fontSize: 14, color: AppColors.warning)),
          ),
        const Spacer(),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PayeeHeader(payee: state.payee),
        const SizedBox(height: 28),
        ReviewCard(draft: state.draft!),
        if (state.error case final error?)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(error, style: const TextStyle(fontSize: 14, color: AppColors.warning)),
          ),
        const Spacer(),
        PrimaryButton(label: 'Approve with passkey', isLoading: isApproving, onPressed: cubit.approve),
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
    final amount = Money.dollars(state.draft!.usd);
    return Column(
      children: [
        const Spacer(),
        Icon(
          failed ? Icons.error_outline_rounded : Icons.check_circle_rounded,
          size: 64,
          color: failed ? AppColors.warning : AppColors.confirmed,
        ),
        const SizedBox(height: 16),
        Text(
          failed ? "This send didn't go through" : '$amount sent',
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          failed
              ? 'Nothing left your balance.'
              : state.outcome == DollarSendState.done
              ? 'To ${state.draft!.toName}.'
              : 'On its way to ${state.draft!.toName}.',
          style: const TextStyle(fontSize: 15, color: AppColors.textSecondary),
        ),
        const Spacer(),
        PrimaryButton(label: 'Done', onPressed: () => context.go(Routes.home)),
      ],
    );
  }
}
