import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/amount_keypad.dart';
import '../../../../core/widgets/fliq_screen.dart';
import '../../../../core/widgets/hero_amount.dart';
import '../../../../core/widgets/primary_button.dart';
import '../cubit/daily_limit_cubit.dart';
import 'daily_limit_screen.dart';

/// Typing a new daily limit: one amount, one save. A raise says it waits 24 hours before it is saved.
class DailyLimitEditorScreen extends StatelessWidget {
  const DailyLimitEditorScreen({super.key});

  static Future<void> open(BuildContext context) {
    final cubit = context.read<DailyLimitCubit>()..startEditing();
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => BlocProvider.value(value: cubit, child: const DailyLimitEditorScreen()),
      ),
    );
  }

  static String note(DailyLimitState state) {
    if (state.typedCents == null) return 'The most that can leave your account in a day.';
    final current = state.limits?.limitCents;
    if (!state.typedIsRaise || current == null) return 'Applies as soon as you save.';
    return 'Takes effect in 24 hours. Your limit stays ${DailyLimitScreen.dollars(current)} until then.';
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<DailyLimitCubit, DailyLimitState>(
    builder: (context, state) {
      final cubit = context.read<DailyLimitCubit>();
      return FliqScreen(
        title: 'Daily limit',
        body: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            children: [
              const Spacer(),
              Text('A day', style: TextStyle(fontSize: 14, color: context.colors.textSecondary)),
              const SizedBox(height: 10),
              HeroAmount(symbol: r'$', value: state.amount.isEmpty ? '0' : state.amount),
              const SizedBox(height: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 36),
                child: Text(
                  note(state),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: state.typedIsRaise ? context.colors.warning : context.colors.textSecondary,
                  ),
                ),
              ),
              const Spacer(),
              AmountKeypad(
                onKey: (key) => cubit.amountChanged('${state.amount}$key'),
                onDelete: () {
                  if (state.amount.isEmpty) return;
                  cubit.amountChanged(state.amount.substring(0, state.amount.length - 1));
                },
                onClear: () => cubit.amountChanged(''),
              ),
              const SizedBox(height: 8),
              if (state.message case final message?)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    message,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: context.colors.warning),
                  ),
                ),
              PrimaryButton(
                label: 'Save',
                icon: Icons.fingerprint_rounded,
                isLoading: state.isWorking,
                onPressed: state.canSave
                    ? () async {
                        final navigator = Navigator.of(context);
                        if (await cubit.save()) navigator.pop();
                      }
                    : null,
              ),
            ],
          ),
        ),
      );
    },
  );
}
