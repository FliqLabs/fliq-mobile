import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/format/money.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/amount_keypad.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/sent_celebration.dart';
import '../../../../core/widgets/swipe_to_send.dart';
import '../../domain/entities/earn_overview.dart';
import '../cubit/earn_move_cubit.dart';
import '../widgets/earn_parts.dart';

const _tabular = [FontFeature.tabularFigures()];

/// The amount screen for putting money in or taking it out: the number, what it earns, the lenders side by side, the
/// keypad and one slide. The same sheet then follows the move to done.
class EarnMoveScreen extends StatefulWidget {
  const EarnMoveScreen({super.key, required this.onClose, this.onMoved});

  final VoidCallback onClose;
  final VoidCallback? onMoved;

  /// Opens over everything as a tall sheet, the way the iPhone does.
  static Future<void> show(BuildContext context, EarnMoveCubit cubit, {VoidCallback? onMoved}) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        useRootNavigator: true,
        backgroundColor: context.colors.sheet,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
        builder: (sheet) => BlocProvider.value(
          value: cubit..loadAvailable(),
          child: EarnMoveScreen(onClose: () => Navigator.of(sheet).pop(), onMoved: onMoved),
        ),
      ).whenComplete(cubit.close);

  @override
  State<EarnMoveScreen> createState() => _EarnMoveScreenState();
}

class _EarnMoveScreenState extends State<EarnMoveScreen> {
  /// How far the slide has gone: the amount turns green as the money goes to work.
  final _slid = ValueNotifier(0.0);

  @override
  void dispose() {
    _slid.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<EarnMoveCubit, EarnMoveState>(
      listenWhen: (before, now) => before.stage != now.stage && now.stage == EarnMoveStage.done,
      listener: (_, _) => widget.onMoved?.call(),
      builder: (context, state) => PopScope(
        canPop: !state.isWorking || state.isSlow,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            switchInCurve: Curves.easeOutBack,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: ScaleTransition(scale: Tween(begin: 0.97, end: 1.0).animate(animation), child: child),
            ),
            child: KeyedSubtree(
              key: ValueKey(state.stage),
              child: switch (state.stage) {
                EarnMoveStage.amount => _amountStep(context, state),
                EarnMoveStage.moving => _Moving(state: state, onClose: widget.onClose),
                EarnMoveStage.done => _Done(state: state, onClose: widget.onClose),
                EarnMoveStage.failed => _Failed(onClose: widget.onClose),
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _amountStep(BuildContext context, EarnMoveState state) {
    final cubit = context.read<EarnMoveCubit>();
    return Column(
      children: [
        const SizedBox(height: 18),
        _Header(title: state.isIn ? 'Add to Earn' : 'Withdraw', enabled: !state.isWorking, onClose: widget.onClose),
        const Spacer(),
        ValueListenableBuilder(
          valueListenable: _slid,
          builder: (context, slid, _) => _Amount(state: state, slid: slid),
        ),
        const SizedBox(height: 6),
        _Note(state: state),
        const SizedBox(height: 16),
        _UseAll(state: state, onTap: cubit.useAll),
        const Spacer(),
        if (state.choices.length > 1) ...[_Lenders(state: state, onPick: cubit.choose), const SizedBox(height: 14)],
        AmountKeypad(onKey: cubit.type, onDelete: cubit.delete, onClear: cubit.clear),
        const SizedBox(height: 10),
        SwipeToSend(
          title: _swipeTitle(state),
          workingTitle: state.approved ? 'Moving' : 'Confirm',
          isWorking: state.isWorking,
          isEnabled: state.canMove || state.isWorking,
          onProgress: (value) => _slid.value = value,
          onSlid: cubit.move,
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  static String _swipeTitle(EarnMoveState state) {
    if (state.isOverAvailable) return 'Not enough';
    if (!state.hasAmount) return 'Enter an amount';
    final amount = '\$${_dollars(state.cents)}';
    return state.isIn ? 'Slide to add $amount' : 'Slide to withdraw $amount';
  }
}

/// "5" for whole dollars, "5.50" otherwise, grouped.
String _dollars(int cents) => cents % 100 == 0 ? Money.grouped(cents ~/ 100) : Money.fromCents(cents);

class _Header extends StatelessWidget {
  const _Header({required this.title, required this.enabled, required this.onClose});

  final String title;
  final bool enabled;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      height: 36,
      width: double.infinity,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Text(
            title,
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: c.textPrimary),
          ),
          Positioned(
            right: 0,
            child: Semantics(
              button: true,
              label: 'Close',
              child: Pressable(
                scale: 0.9,
                onTap: enabled ? onClose : null,
                child: Glass.circle(size: 36, child: FliqIcon('xmark', size: 16, color: c.textSecondary)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Amount extends StatelessWidget {
  const _Amount({required this.state, required this.slid});

  final EarnMoveState state;
  final double slid;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = '\$${state.amount.isEmpty ? '0' : state.amount}';
    final color = state.amount.isEmpty
        ? c.textTertiary
        : state.isOverAvailable
        ? c.danger
        : Color.lerp(c.textPrimary, c.confirmed, state.canMove ? slid : 0)!;
    return SizedBox(
      height: 88,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: TweenAnimationBuilder<double>(
          key: ValueKey(state.isOverAvailable),
          tween: Tween(begin: 0, end: state.isOverAvailable ? 1 : 0),
          duration: const Duration(milliseconds: 400),
          builder: (context, shake, child) => Transform.translate(
            offset: Offset(7 * (shake * (1 - shake) * 4) * (shake < 0.5 ? 1 : -1), 0),
            child: child,
          ),
          child: Text(
            text,
            maxLines: 1,
            style: TextStyle(
              fontSize: 72,
              fontWeight: FontWeight.w600,
              letterSpacing: -2,
              color: color,
              fontFeatures: _tabular,
            ),
          ),
        ),
      ),
    );
  }
}

/// One line under the amount: what it earns a year, or what went wrong.
class _Note extends StatelessWidget {
  const _Note({required this.state});

  final EarnMoveState state;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (text, color) = switch (state) {
      EarnMoveState(problem: final problem?) => (problem, c.warning),
      EarnMoveState(isIn: true, isOverAvailable: false) when state.yearlyCents >= 1 => (
        'Earns about \$${Money.fromCents(state.yearlyCents)} a year',
        c.confirmed,
      ),
      _ => (' ', c.textSecondary),
    };
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: Text(
        text,
        key: ValueKey(text),
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: color, fontFeatures: _tabular),
      ),
    );
  }
}

/// What there is to move, and the way to move all of it, in one button.
class _UseAll extends StatelessWidget {
  const _UseAll({required this.state, required this.onTap});

  final EarnMoveState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final available = state.availableCents;
    final over = state.isOverAvailable;
    final label = available == null ? 'Use all' : '${over ? 'You have \$' : 'Use all \$'}${_dollars(available)}';
    return Pressable(
      onTap: available == null || state.isWorking ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 14),

        decoration: ShapeDecoration(
          color: over ? c.danger.withValues(alpha: 0.14) : c.surfaceRaised,
          shape: const StadiumBorder(),
        ),
        child: Center(
          widthFactor: 1,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: over ? c.danger : c.textSecondary,
              fontFeatures: _tabular,
            ),
          ),
        ),
      ),
    );
  }
}

/// The lenders side by side. The light behind the picked one slides across.
class _Lenders extends StatelessWidget {
  const _Lenders({required this.state, required this.onPick});

  final EarnMoveState state;
  final ValueChanged<EarnProduct> onPick;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final picked = state.choices.indexWhere((choice) => choice.id == state.product.id);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: c.wash(0.04), borderRadius: BorderRadius.circular(22)),
      child: LayoutBuilder(
        builder: (context, box) {
          final width = box.maxWidth / state.choices.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutBack,
                left: width * picked,
                top: 0,
                bottom: 0,
                width: width,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: c.wash(0.1), borderRadius: BorderRadius.circular(18)),
                ),
              ),
              Row(
                children: [
                  for (final choice in state.choices)
                    Expanded(child: _lender(context, choice, choice.id == state.product.id)),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _lender(BuildContext context, EarnProduct choice, bool picked) {
    final c = context.colors;
    return Semantics(
      button: true,
      selected: picked,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: state.isWorking ? null : () => onPick(choice),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: picked ? 1 : 0.6,
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                EarnProductLogo(id: choice.id, size: 30),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        choice.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: c.textPrimary),
                      ),
                      Text(
                        state.isIn ? EarnRate.percent(choice.apy) : '\$${Money.fromCents(choice.balanceCents)}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: picked && state.isIn ? c.confirmed : c.textSecondary,
                          fontFeatures: _tabular,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Moving extends StatelessWidget {
  const _Moving({required this.state, required this.onClose});

  final EarnMoveState state;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      children: [
        const Spacer(),
        _MovingMark(logo: state.product.id),
        const SizedBox(height: 22),
        Text(
          state.isIn ? 'Putting it to work' : 'Bringing it back',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: c.textPrimary),
        ),
        AnimatedOpacity(
          duration: const Duration(milliseconds: 300),
          opacity: state.isSlow ? 1 : 0,
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Taking longer than usual. You can close this, it carries on by itself.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: c.textSecondary),
            ),
          ),
        ),
        const Spacer(),
        if (state.isSlow) _DoneButton(onClose: onClose),
      ],
    );
  }
}

/// While the move confirms: the lender's mark with a ring running round it.
class _MovingMark extends StatelessWidget {
  const _MovingMark({required this.logo});

  final String logo;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 92,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Positioned.fill(
          child: CircularProgressIndicator(
            strokeWidth: 4,
            strokeCap: StrokeCap.round,
            color: context.colors.confirmed,
            backgroundColor: context.colors.hairline,
          ),
        ),
        EarnProductLogo(id: logo, size: 56),
      ],
    ),
  );
}

class _Done extends StatelessWidget {
  const _Done({required this.state, required this.onClose});

  final EarnMoveState state;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const Spacer(),
      SentCelebration(
        cents: state.movedCents ?? state.cents,
        caption: state.isIn
            ? 'Now earning ${EarnRate.percent(state.product.apy)} a year with ${state.product.name}'
            : 'Back in your balance',
      ),
      const Spacer(),
      _DoneButton(onClose: onClose),
    ],
  );
}

class _Failed extends StatelessWidget {
  const _Failed({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      children: [
        const Spacer(),
        FliqIcon('exclamationmark.circle', size: 44, color: c.warning),
        const SizedBox(height: 14),
        Text(
          "That didn't go through",
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: c.textPrimary),
        ),
        const SizedBox(height: 14),
        Text(
          'Nothing moved. Your dollars are where they were.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, color: c.textSecondary),
        ),
        const Spacer(),
        _DoneButton(onClose: onClose),
      ],
    );
  }
}

class _DoneButton extends StatelessWidget {
  const _DoneButton({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: PrimaryButton(label: 'Done', onPressed: onClose),
  );
}
