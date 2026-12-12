import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format/money.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/ground.dart';
import '../../../../core/widgets/list_row.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../identity/presentation/widgets/identity_form.dart';
import '../../domain/entities/bank_top_up.dart';
import '../cubit/add_money_cubit.dart';
import '../widgets/pay_by_countdown.dart';
import '../widgets/pay_in_card.dart';

class AddMoneyScreen extends StatelessWidget {
  const AddMoneyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AddMoneyCubit, AddMoneyState>(
      builder: (context, state) => Scaffold(
        appBar: AppBar(
          title: const Text('Add money'),
          leading: state.stage == AddMoneyStage.identity
              ? BackButton(onPressed: context.read<AddMoneyCubit>().backToAmount)
              : null,
        ),
        extendBodyBehindAppBar: true,
        body: Ground(
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: switch (state.stage) {
                AddMoneyStage.amount => _Amount(state: state),
                AddMoneyStage.identity => IdentityForm(
                  onSubmit: context.read<AddMoneyCubit>().submitIdentity,
                  isLoading: state.isBusy,
                  error: state.error,
                ),
                AddMoneyStage.paying => _Paying(topUp: state.topUp!),
                AddMoneyStage.finished => _Finished(topUp: state.topUp!),
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Amount extends StatefulWidget {
  const _Amount({required this.state});

  final AddMoneyState state;

  @override
  State<_Amount> createState() => _AmountState();
}

class _AmountState extends State<_Amount> {
  static const quickAmounts = [5000, 10000, 20000];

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
    final cubit = context.read<AddMoneyCubit>();
    final state = widget.state;
    final note = state.error ?? state.amountProblem;
    return Column(
      children: [
        const Spacer(),
        TextField(
          autofocus: true,
          textAlign: TextAlign.center,
          keyboardType: TextInputType.number,
          onChanged: cubit.amountChanged,
          controller: _amount,
          style: const TextStyle(fontSize: 56, fontWeight: FontWeight.w300),
          decoration: const InputDecoration(hintText: '₦0', prefixText: '₦', filled: false, border: InputBorder.none),
        ),
        const Text(
          'Pay from any Nigerian bank. Up to ₦50,000 at a time.',
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          children: [
            for (final naira in quickAmounts)
              ActionChip(
                label: Text(Money.naira(naira.toDouble())),
                onPressed: () => cubit.pickAmount(naira),
                backgroundColor: AppColors.surfaceRaised,
                side: BorderSide.none,
                shape: const StadiumBorder(),
              ),
          ],
        ),
        if (note != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              note,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: AppColors.warning),
            ),
          ),
        const Spacer(),
        ListRow(
          title: 'From another app',
          subtitle: 'An exchange or wallet that sends USDC on Solana',
          leading: const RoundMark(child: Icon(Icons.south_rounded)),
          onTap: () => context.push(Routes.receive),
          showsDivider: false,
        ),
        const SizedBox(height: 12),
        PrimaryButton(label: 'Continue', isLoading: state.isBusy, onPressed: state.canContinue ? cubit.start : null),
      ],
    );
  }
}

class _Paying extends StatelessWidget {
  const _Paying({required this.topUp});

  final BankTopUp topUp;

  @override
  Widget build(BuildContext context) {
    final received = topUp.state == TopUpState.paidIn;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        Text(
          received ? 'Payment received' : 'Send exactly this amount',
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          received
              ? 'Your dollars are on the way. You can leave this screen.'
              : 'Transfer from your bank app. We add it as soon as it lands.',
          style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 20),
        PayInCard(topUp: topUp),
        const SizedBox(height: 16),
        if (!received) PayByCountdown(payBy: topUp.payBy),
        const Spacer(),
        PrimaryButton(
          label: received ? 'Done' : "I've sent it",
          filled: received,
          onPressed: () => context.go(Routes.home),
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
      TopUpState.delivered => ('${Money.dollars(topUp.usd)} added', 'It is in your balance now.'),
      TopUpState.refunded => ('Money sent back', 'We returned your naira to your bank account.'),
      TopUpState.expired => ('This account expired', 'Nothing was paid in. Start again when you are ready.'),
      _ => ("This top-up didn't go through", 'If you paid, it will be sent back to your bank account.'),
    };
    return Column(
      children: [
        const Spacer(),
        Icon(
          delivered ? Icons.check_circle_rounded : Icons.error_outline_rounded,
          size: 64,
          color: delivered ? AppColors.confirmed : AppColors.warning,
        ),
        const SizedBox(height: 16),
        Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text(
          detail,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 15, color: AppColors.textSecondary),
        ),
        const Spacer(),
        PrimaryButton(label: 'Done', onPressed: () => context.go(Routes.home)),
      ],
    );
  }
}
