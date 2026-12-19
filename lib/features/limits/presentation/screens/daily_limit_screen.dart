import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/format/money.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fact_rows.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/fliq_screen.dart';
import '../../../../core/widgets/grouped.dart';
import '../../../../core/widgets/hero_amount.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../pay/domain/entities/dollar_amount.dart';
import '../../domain/entities/limits.dart';
import '../cubit/daily_limit_cubit.dart';
import 'daily_limit_editor_screen.dart';

/// Settings > Your daily limit. The most that can leave the account in a day, chosen by the person. Lowering is
/// instant; raising or removing it waits a day, so someone holding an unlocked phone can't lift it and empty the account.
class DailyLimitScreen extends StatelessWidget {
  const DailyLimitScreen({super.key});

  static Future<void> open(BuildContext context) {
    final cubit = context.read<DailyLimitCubit>();
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(value: cubit, child: const DailyLimitScreen()),
      ),
    );
  }

  static final _when = DateFormat('d MMM y, h:mm a');

  static String dollars(int cents) => Money.dollars(DollarAmount.decimal(cents));

  static String pendingTitle(PendingLimit pending) => switch (pending.limitCents) {
    final cents? => 'Going up to ${dollars(cents)}',
    null => 'Your limit is being removed',
  };

  static String pendingDetail(PendingLimit pending) =>
      'On ${_when.format(pending.effectiveAt.toLocal())}. Until then your limit stays as it is.';

  @override
  Widget build(BuildContext context) => BlocBuilder<DailyLimitCubit, DailyLimitState>(
    builder: (context, state) {
      final cubit = context.read<DailyLimitCubit>();
      final limits = state.limits;
      return FliqScreen(
        title: 'Daily limit',
        bottom: limits == null ? null : _Actions(limits: limits, isWorking: state.isWorking),
        body: RefreshIndicator(
          onRefresh: cubit.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              if (limits != null) ...[
                _Summary(limits: limits),
                if (limits.pending case final pending?) _PendingCard(pending: pending, isWorking: state.isWorking),
                const SectionLabel('How it works'),
                const FactGroup(
                  facts: [
                    ('arrow.up.arrow.down', 'Covers cash-outs, payments to people and sends to other wallets.'),
                    ('checkmark.shield', 'Lowering your limit is instant.'),
                    ('clock', 'Raising it takes 24 hours, and we tell you when it is asked for.'),
                  ],
                ),
              ] else if (!state.loaded)
                Padding(
                  padding: const EdgeInsets.only(top: 80),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2, color: context.colors.textSecondary)),
                ),
              if (state.message case final message?) WarningText(message),
            ],
          ),
        ),
      );
    },
  );
}

class _Summary extends StatelessWidget {
  const _Summary({required this.limits});

  final Limits limits;

  @override
  Widget build(BuildContext context) {
    final limit = limits.limitCents;
    if (limit == null) {
      return StatusHeader(
        icon: 'checkmark.shield',
        color: context.colors.textSecondary,
        title: 'No daily limit',
        detail: 'Set the most that can leave your account in a day. If your phone is ever stolen, that is the most anyone could take.',
      );
    }
    final full = limits.usedFraction >= 1;
    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: Column(
        children: [
          Text('Most that can leave in a day', style: TextStyle(fontSize: 14, color: context.colors.textSecondary)),
          const SizedBox(height: 10),
          HeroAmount(symbol: r'$', value: Money.amount(DollarAmount.decimal(limit))),
          const SizedBox(height: 16),
          SizedBox(
            width: 220,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: limits.usedFraction,
                minHeight: 6,
                backgroundColor: context.colors.surfaceRaised,
                color: full ? context.colors.warning : context.colors.confirmed,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '${DailyLimitScreen.dollars(limits.remainingCents ?? 0)} left for the next 24 hours',
            style: TextStyle(fontSize: 14, color: context.colors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _PendingCard extends StatelessWidget {
  const _PendingCard({required this.pending, required this.isWorking});

  final PendingLimit pending;
  final bool isWorking;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 24),
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: context.colors.surface, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FliqIcon('clock', size: 22, color: context.colors.warning),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DailyLimitScreen.pendingTitle(pending),
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      DailyLimitScreen.pendingDetail(pending),
                      style: TextStyle(fontSize: 13, color: context.colors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: isWorking ? null : context.read<DailyLimitCubit>().cancelPending,
            style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 36)),
            child: Text(
              'Cancel this change',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: context.colors.danger),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Actions extends StatelessWidget {
  const _Actions({required this.limits, required this.isWorking});

  final Limits limits;
  final bool isWorking;

  /// A removal already waiting can't be asked for twice.
  bool get canRemove => limits.hasLimit && (limits.pending == null || limits.pending!.limitCents != null);

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      PrimaryButton(
        label: limits.hasLimit ? 'Change limit' : 'Set a limit',
        onPressed: isWorking ? null : () => DailyLimitEditorScreen.open(context),
      ),
      if (canRemove)
        TextButton(
          onPressed: isWorking ? null : () => _confirmRemoval(context),
          child: Text(
            'Remove limit',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: context.colors.textSecondary),
          ),
        ),
    ],
  );

  void _confirmRemoval(BuildContext context) {
    final cubit = context.read<DailyLimitCubit>();
    showModalBottomSheet<void>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Remove your daily limit?', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Text(
                'It stays in place for 24 hours, then there is no limit. You can cancel any time before that.',
                style: TextStyle(fontSize: 15, color: context.colors.textSecondary),
              ),
              const SizedBox(height: 20),
              PrimaryButton(
                label: 'Remove limit',
                onPressed: () {
                  Navigator.of(sheet).pop();
                  cubit.remove();
                },
              ),
              const SizedBox(height: 10),
              PrimaryButton(label: 'Cancel', filled: false, onPressed: () => Navigator.of(sheet).pop()),
            ],
          ),
        ),
      ),
    );
  }
}
