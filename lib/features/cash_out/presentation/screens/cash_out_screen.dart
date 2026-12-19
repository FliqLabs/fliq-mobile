import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/fliq_screen.dart';
import '../../domain/entities/cash_out.dart';
import '../cubit/cash_out_cubit.dart';
import '../widgets/amount_step.dart';
import '../widgets/confirm_step.dart';
import '../widgets/tracking_step.dart';

/// Cash out to a saved account: the amount on its own screen, then Confirm with the held rate, then the payout followed
/// until the bank is paid.
class CashOutScreen extends StatelessWidget {
  const CashOutScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<CashOutCubit, CashOutState>(
    builder: (context, state) {
      final cubit = context.read<CashOutCubit>();
      return PopScope(
        canPop: state.step == CashOutStep.amount,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) cubit.back();
        },
        child: FliqScreen(
          title: switch (state.step) {
            CashOutStep.amount => null,
            CashOutStep.confirm => 'Confirm',
            CashOutStep.tracking => switch (state.cashOut?.phase) {
              CashOutPhase.paid => 'Paid',
              CashOutPhase.refunded => 'Refunded',
              _ => null,
            },
          },
          showsBack: state.step != CashOutStep.tracking && !state.isSending,
          body: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: switch (state.step) {
              CashOutStep.amount => AmountStep(state: state),
              CashOutStep.confirm => ConfirmStep(state: state),
              CashOutStep.tracking => TrackingStep(state: state),
            },
          ),
        ),
      );
    },
  );
}
