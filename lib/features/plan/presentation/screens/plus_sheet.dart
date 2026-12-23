import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/format/money.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_type.dart';
import '../../../../core/widgets/aurora.dart';
import '../../../../core/widgets/chip_label.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/hero_amount.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/wordmark.dart';
import '../../../earn/presentation/widgets/earn_parts.dart';
import '../../../pay/presentation/widgets/review_card.dart';
import '../../domain/entities/plan.dart';
import '../cubit/plan_cubit.dart';
import '../cubit/plus_cubit.dart';
import '../widgets/plus_marks.dart';

/// fliq Plus: one payment for a month of covered sends and double points, approved with the passkey like any send.
/// Built from fliq's own pieces: the aurora, a glass tile with the mark, glass rows, the inverse capsule. Nothing
/// renews by itself. After the payment the sheet stays and says the person is on, so it never looks like nothing
/// happened.
class PlusSheet extends StatelessWidget {
  const PlusSheet({super.key, required this.onClose});

  final VoidCallback onClose;

  /// Opens over everything as a tall sheet, the way the iPhone does. Needs a [PlanCubit] above [context].
  static Future<void> show(BuildContext context) {
    final plan = context.read<PlanCubit>();
    final cubit = getIt<PlusCubit>(param1: plan.load);
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      useRootNavigator: true,
      backgroundColor: context.colors.sheet,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (sheet) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: plan),
          BlocProvider.value(value: cubit),
        ],
        child: FractionallySizedBox(heightFactor: 0.94, child: PlusSheet(onClose: () => Navigator.of(sheet).pop())),
      ),
    ).whenComplete(cubit.close);
  }

  @override
  Widget build(BuildContext context) {
    final plan = context.watch<PlanCubit>().state.overview;
    return BlocBuilder<PlusCubit, PlusState>(
      builder: (context, state) => PopScope(
        canPop: !state.isWorking,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: KeyedSubtree(
            key: ValueKey(
              state.stage == PlusStage.joined
                  ? 'joined'
                  : state.stage == PlusStage.pitch || state.stage == PlusStage.drafting
                  ? 'pitch'
                  : 'confirm',
            ),
            child: switch (state.stage) {
              PlusStage.pitch || PlusStage.drafting => _Pitch(plan: plan, state: state, onClose: onClose),
              PlusStage.confirming || PlusStage.approving => _Confirm(plan: plan, state: state),
              PlusStage.joined => _Welcome(plan: plan, onClose: onClose),
            },
          ),
        ),
      ),
    );
  }
}

class _Pitch extends StatelessWidget {
  const _Pitch({required this.plan, required this.state, required this.onClose});

  final PlanOverview? plan;
  final PlusState state;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final plan = this.plan;
    return Stack(
      children: [
        const Positioned.fill(child: Aurora(strength: 0.55)),
        Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: Semantics(
                        button: true,
                        label: 'Close',
                        child: Pressable(
                          scale: 0.9,
                          onTap: onClose,
                          child: Glass.circle(size: 36, child: FliqIcon('xmark', size: 15, color: c.textSecondary)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const EarnRise(order: 0, child: PlusMark()),
                    const SizedBox(height: 22),
                    EarnRise(
                      order: 1,
                      child: Column(
                        children: [
                          Text(
                            'fliq Plus',
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.8,
                              color: c.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Text(
                              plan?.isOn ?? false
                                  ? 'Your month of sends on us is on.'
                                  : 'A month of sends on us, and double points.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 16, color: c.textSecondary),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (plan != null) ...[
                      const SizedBox(height: 28),
                      EarnRise(order: 2, child: _Perks(plan: plan)),
                      const SizedBox(height: 12),
                      EarnRise(order: 3, child: _Standing(plan: plan)),
                    ],
                  ],
                ),
              ),
            ),
            _Footer(plan: plan, state: state),
          ],
        ),
      ],
    );
  }
}

class _Perks extends StatelessWidget {
  const _Perks({required this.plan});

  final PlanOverview plan;

  @override
  Widget build(BuildContext context) => Glass(
    radius: 24,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Column(
      children: [
        _Perk(
          icon: 'bolt',
          title: '${plan.plus.coveredSends} covered sends',
          text: 'No network fee for ${plan.plus.days} days. You have ${plan.free.coveredSends} a month now.',
        ),
        _Perk(
          icon: 'sparkles',
          title: '${plan.plus.pointsMultiplier}× points',
          text: 'Every friend who joins earns you double.',
        ),
        const _Perk(
          icon: 'arrow.counterclockwise',
          title: 'Renews only when you say',
          text: 'One payment. It ends on its own.',
          isLast: true,
        ),
      ],
    ),
  );
}

class _Perk extends StatelessWidget {
  const _Perk({required this.icon, required this.title, required this.text, this.isLast = false});

  final String icon;
  final String title;
  final String text;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        border: isLast ? null : Border(bottom: BorderSide(color: c.hairline, width: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: c.wash(0.08), shape: BoxShape.circle),
            child: FliqIcon(icon, size: 20, color: c.textPrimary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c.textPrimary),
                ),
                const SizedBox(height: 3),
                Text(text, style: TextStyle(fontSize: 14, color: c.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Where the person is now, in the same chip the rest of the app uses for status.
class _Standing extends StatelessWidget {
  const _Standing({required this.plan});

  final PlanOverview plan;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Row(
        children: [
          ChipLabel(text: plan.isOn ? 'Plus' : 'Free plan', color: plan.isOn ? c.confirmed : c.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              plan.pending ? 'Starting as soon as your payment lands' : plan.sendsLine,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: c.textSecondary,
                fontFeatures: AppType.tabular,
              ),
            ),
          ),
          if (plan.isPlus && plan.endsAt != null)
            Text(
              'Until ${PlanOverview.dayMonth(plan.endsAt!)}',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: c.textTertiary),
            ),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.plan, required this.state});

  final PlanOverview? plan;
  final PlusState state;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final plan = this.plan;
    return ColoredBox(
      color: c.sheet,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (state.problem case final problem?)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  problem,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: c.warning),
                ),
              ),
            PrimaryButton(
              label: plan?.buyLabel ?? 'fliq Plus',
              isLoading: state.stage == PlusStage.drafting,
              onPressed: plan == null ? null : context.read<PlusCubit>().buy,
            ),
            if (plan != null) ...[
              const SizedBox(height: 10),
              Text(
                'One ${plan.price} payment from your balance · no subscription',
                style: TextStyle(fontSize: 13, color: c.textTertiary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The same confirm as a send: who, how much, what it covers, then the passkey.
class _Confirm extends StatelessWidget {
  const _Confirm({required this.plan, required this.state});

  final PlanOverview? plan;
  final PlusState state;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final cubit = context.read<PlusCubit>();
    final draft = state.draft!;
    final isApproving = state.stage == PlusStage.approving;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 24),
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.asset('assets/images/fliq_mark.png', width: 64, height: 64, fit: BoxFit.cover),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            "You're sending ${draft.toName}",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, color: c.textSecondary),
          ),
          const SizedBox(height: 8),
          Center(
            child: HeroAmount(symbol: '\$', value: Money.amount(draft.usd)),
          ),
          const SizedBox(height: 8),
          Text(
            'instant · ${ReviewCard.fee(draft) == 'Free' ? 'no fee' : '${ReviewCard.fee(draft)} fee'}',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: c.textSecondary),
          ),
          const SizedBox(height: 32),
          ReviewCard(draft: draft, covers: plan?.covers),
          const Spacer(),
          if (state.problem case final problem?)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(
                problem,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: c.warning),
              ),
            ),
          PrimaryButton(
            label: 'Approve with passkey',
            icon: 'touchid',
            isLoading: isApproving,
            onPressed: cubit.approve,
          ),
          const SizedBox(height: 10),
          PrimaryButton(label: 'Not now', filled: false, onPressed: isApproving ? null : cubit.back),
        ],
      ),
    );
  }
}

/// The moment after the payment: the person is a member now, and the screen says so before it goes.
class _Welcome extends StatelessWidget {
  const _Welcome({required this.plan, required this.onClose});

  final PlanOverview? plan;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final plus = plan?.plus;
    return Stack(
      children: [
        const Positioned.fill(child: Aurora(strength: 0.9)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              const Spacer(),
              Transform.scale(scale: 1.15, child: const PlusMark()),
              const SizedBox(height: 30),
              Semantics(
                label: "You're on fliq Plus",
                excludeSemantics: true,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      "You're on",
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.8,
                        color: c.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Wordmark(size: 32),
                    const SizedBox(width: 8),
                    const PlusTag(size: 15),
                  ],
                ),
              ),
              if (plus != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                  child: Text(
                    '${plus.coveredSends} covered sends for the next ${plus.days} days, '
                    'and ${plus.pointsMultiplier}× points on every friend who joins.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, color: c.textSecondary),
                  ),
                ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: PrimaryButton(label: 'Done', onPressed: onClose),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
