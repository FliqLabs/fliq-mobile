import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_type.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../domain/entities/activity_item.dart';
import '../../domain/entities/activity_line.dart';
import '../../domain/entities/receipt_document.dart';
import '../cubit/activity_cubit.dart';
import '../cubit/activity_detail_cubit.dart';
import 'activity_row.dart';
import 'receipt_share.dart';

/// Tapping any Activity or Recent row: the mark, who, how much and when, a timeline of what happened, then the
/// facts, and the receipt to share. It follows the row while the money is on its way.
class ActivityDetailSheet extends StatelessWidget {
  const ActivityDetailSheet({super.key, required this.item});

  final ActivityItem item;

  static Future<void> show(BuildContext context, ActivityLine line) {
    final activity = context.read<ActivityCubit>();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.colors.sheet,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: activity),
          BlocProvider(create: (_) => getIt<ActivityDetailCubit>()..watch(line.item)),
        ],
        child: ActivityDetailSheet(item: line.item),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final detail = context.watch<ActivityDetailCubit>().state;
    final activity = context.watch<ActivityCubit>().state;
    final current = detail.live(activity.item(item.id) ?? item);
    final line = activity.line(current, bankReference: detail.cashOut?.reference);
    return ActivityDetailView(line: line);
  }
}

class ActivityDetailView extends StatelessWidget {
  const ActivityDetailView({super.key, required this.line});

  final ActivityLine line;

  @override
  Widget build(BuildContext context) {
    final refused = line.outcome == ActivityOutcome.refused;
    return Column(
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Pressable(
              onTap: () => Navigator.of(context).maybePop(),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: context.colors.glassFill, shape: BoxShape.circle),
                child: FliqIcon('xmark', size: 20, color: context.colors.textPrimary, semanticLabel: 'Close'),
              ),
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
            child: Column(
              children: [
                const SizedBox(height: 8),
                ActivityMark(badge: line.badge, size: 64, moving: line.isMoving),
                const SizedBox(height: 14),
                Text(
                  line.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    line.amount,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 44,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -1,
                      fontFeatures: AppType.tabular,
                      color: refused ? context.colors.textTertiary : context.colors.textPrimary,
                      decoration: refused ? TextDecoration.lineThrough : null,
                      decorationColor: context.colors.textTertiary,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(ActivityLine.time(line.date), style: TextStyle(fontSize: 16, color: context.colors.textSecondary)),
                const SizedBox(height: 24),
                _Timeline(line: line),
                const SizedBox(height: 20),
                _Facts(line: line),
                const SizedBox(height: 24),
                PrimaryButton(
                  label: 'Share receipt',
                  icon: 'square.and.arrow.up',
                  filled: false,
                  onPressed: () => unawaited(ReceiptShare.choose(context, ReceiptDocument.of(line))),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.line});

  final ActivityLine line;

  String get _header => switch (line.outcome) {
    ActivityOutcome.done => switch (line.category) {
      'Deposit' => 'Deposit completed',
      'Cash out' => 'Cash out completed',
      _ => 'Transfer completed',
    },
    ActivityOutcome.moving => 'In progress',
    ActivityOutcome.refunded => 'Refunded to your balance',
    ActivityOutcome.refused => 'Refused by fliq',
    ActivityOutcome.failed => "Didn't go through",
  };

  Widget _mark(BuildContext context) => switch (line.outcome) {
    ActivityOutcome.done => FliqIcon('checkmark.circle.fill', size: 22, color: context.colors.confirmed),
    ActivityOutcome.moving => SizedBox.square(
      dimension: 18,
      child: CircularProgressIndicator(strokeWidth: 2, color: context.colors.textSecondary),
    ),
    ActivityOutcome.refunded => FliqIcon('arrow.counterclockwise', size: 20, color: context.colors.textSecondary),
    ActivityOutcome.refused ||
    ActivityOutcome.failed => FliqIcon('exclamationmark.circle', size: 22, color: context.colors.warning),
  };

  @override
  Widget build(BuildContext context) {
    final steps = line.steps;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.colors.glassFill,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: context.colors.glassStroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(_header, style: TextStyle(fontSize: 16, color: context.colors.textSecondary)),
              ),
              _mark(context),
            ],
          ),
          const SizedBox(height: 18),
          for (final (index, step) in steps.indexed)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 10,
                    child: Column(
                      children: [
                        const SizedBox(height: 7),
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: step.done
                                ? context.colors.confirmed
                                : line.isMoving
                                ? context.colors.textTertiary
                                : context.colors.warning,
                          ),
                        ),
                        if (index < steps.length - 1)
                          Expanded(
                            child: Container(
                              width: 2,
                              margin: const EdgeInsets.only(top: 4),
                              color: step.done ? context.colors.confirmed : context.colors.hairline,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: index < steps.length - 1 ? 16 : 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(step.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500)),
                          const SizedBox(height: 3),
                          Text(step.detail, style: TextStyle(fontSize: 15, color: context.colors.textSecondary)),
                        ],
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

class _Facts extends StatelessWidget {
  const _Facts({required this.line});

  final ActivityLine line;

  @override
  Widget build(BuildContext context) => SelectionArea(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        children: [
          for (final (label, value) in line.facts.where((fact) => fact.$2.isNotEmpty))
            _FactRow(
              label: label,
              value: value,
              color: label == 'Status' ? toneColor(context, line.tone) : context.colors.textPrimary,
            ),
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: context.colors.hairline)),
            ),
            child: _FactRow(label: 'Category', value: line.category, color: context.colors.textPrimary),
          ),
        ],
      ),
    ),
  );
}

class _FactRow extends StatelessWidget {
  const _FactRow({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(label, style: TextStyle(fontSize: 16, color: context.colors.textSecondary)),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 16, color: color, fontFeatures: AppType.tabular),
          ),
        ),
      ],
    ),
  );
}
