import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/ground.dart';
import '../../../../core/widgets/primary_button.dart';
import '../cubit/dollar_account_cubit.dart';

/// Shown over everything until an account without a dollar account has one, as the iPhone's
/// `DollarAccountGateView`. It cannot be dismissed: the gate closes on its own once the server says the account is
/// there.
class DollarAccountGateScreen extends StatelessWidget {
  const DollarAccountGateScreen({super.key});

  static const eyebrow = 'One step before you start';
  static const title = 'Set up your dollar account';
  static const body =
      'fliq now keeps your money in a dollar account that only you control. It takes a moment and your fingerprint '
      'or screen lock.';

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: Ground(
          child: SafeArea(
            // The card sits in the middle of what is left under the words; on a short screen the page scrolls.
            child: CustomScrollView(
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 24),
                        Text(eyebrow, style: TextStyle(fontSize: 15, color: c.textSecondary)),
                        const SizedBox(height: 6),
                        Text(title, style: TextStyle(fontSize: 32, letterSpacing: -0.8, color: c.textPrimary)),
                        const SizedBox(height: 10),
                        Text(body, style: TextStyle(fontSize: 15, color: c.textSecondary)),
                        const Spacer(),
                        const SizedBox(height: 24),
                        const Glass(radius: 28, width: double.infinity, child: DollarAccountSetUpCard()),
                        const SizedBox(height: 24),
                        const Spacer(),
                      ],
                    ),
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

/// The set-up card, the iPhone's `MoveDollarsSheet`: the three steps, each ticked as it is done, and one button.
class DollarAccountSetUpCard extends StatelessWidget {
  const DollarAccountSetUpCard({super.key});

  static const detail = 'A new passkey on this phone replaces your fliq passkey. You sign in with it as before.';
  static const doneDetail = 'Your name, contacts, saved banks and history are all here.';

  static String buttonLabel(DollarAccountState state) {
    if (state.isDone) return 'All set';
    if (state.step case final step?) return step.working;
    return state.problem == null ? 'Continue with passkey' : 'Try again';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return BlocBuilder<DollarAccountCubit, DollarAccountState>(
      builder: (context, state) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _VaultToWallet(moving: state.isWorking, done: state.isDone),
            const SizedBox(height: 18),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Text(
                state.isDone ? "You're on your dollar wallet" : 'Your dollar wallet',
                key: ValueKey(state.isDone),
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: c.textPrimary),
              ),
            ),
            const SizedBox(height: 6),
            Text(state.isDone ? doneDetail : detail, style: TextStyle(fontSize: 14, color: c.textSecondary)),
            const SizedBox(height: 18),
            Glass(
              radius: 18,
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (index, step) in DollarAccountStep.values.indexed) ...[
                    if (index > 0) const SizedBox(height: 14),
                    _StepRow(step: step, state: state.stateOf(step)),
                  ],
                ],
              ),
            ),
            if (state.problem case final problem?) ...[
              const SizedBox(height: 18),
              Text(problem, style: TextStyle(fontSize: 14, color: c.warning)),
            ],
            const SizedBox(height: 18),
            PrimaryButton(
              label: buttonLabel(state),
              icon: state.isDone ? 'checkmark' : null,
              isLoading: state.isWorking,
              onPressed: state.isWorking || state.isDone ? null : context.read<DollarAccountCubit>().setUp,
            ),
          ],
        ),
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.step, required this.state});

  final DollarAccountStep step;
  final SetUpStepState state;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        SizedBox.square(
          dimension: 20,
          child: switch (state) {
            SetUpStepState.waiting => DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: c.wash(0.2), width: 1.5),
              ),
            ),
            SetUpStepState.working => const Padding(
              padding: EdgeInsets.all(2),
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SetUpStepState.done => FliqIcon('checkmark.circle.fill', size: 20, color: c.confirmed),
          },
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            step.title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: state == SetUpStepState.working ? FontWeight.w600 : FontWeight.w400,
              color: state == SetUpStepState.waiting ? c.textTertiary : c.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

/// The vault on the left, the dollar wallet on the right, and a dashed line between them.
class _VaultToWallet extends StatelessWidget {
  const _VaultToWallet({required this.moving, required this.done});

  final bool moving;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          children: [
            _End(child: FliqIcon('building.columns', size: 28, color: c.wash(done ? 0.3 : 0.9))),
            Expanded(
              child: SizedBox(
                height: 76,
                child: CustomPaint(painter: _DashedLine(c.wash(0.15), moving: moving)),
              ),
            ),
            _End(
              child: done
                  ? FliqIcon('checkmark', size: 28, color: c.confirmed)
                  : Text(
                      r'$',
                      style: TextStyle(fontSize: 26, fontWeight: FontWeight.w300, color: c.textPrimary, height: 1),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _End extends StatelessWidget {
  const _End({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Glass.circle(size: 64, child: Center(child: child));
}

class _DashedLine extends CustomPainter {
  _DashedLine(this.color, {required this.moving});

  final Color color;
  final bool moving;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final mid = size.height / 2;
    for (var x = 0.0; x < size.width; x += 10) {
      canvas.drawLine(Offset(x, mid), Offset((x + 4).clamp(0, size.width), mid), paint);
    }
    if (!moving) return;
    final dot = Paint()..color = AppColors.brand;
    for (final phase in [0.2, 0.5, 0.8]) {
      canvas.drawCircle(Offset(size.width * phase, mid), 4, dot);
    }
  }

  @override
  bool shouldRepaint(_DashedLine old) => old.color != color || old.moving != moving;
}
