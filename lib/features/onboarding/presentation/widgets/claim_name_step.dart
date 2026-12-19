import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/chip_label.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/travelling_border.dart';
import '../../domain/entities/fliq_name.dart';
import '../cubit/claim_name_cubit.dart';
import 'onboarding_text.dart';

class ClaimNameStep extends StatelessWidget {
  const ClaimNameStep({super.key, required this.state});

  static const tintChange = Duration(milliseconds: 250);

  final ClaimNameState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ClaimNameCubit>();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          const SizedBox(height: 36),
          const OnboardingTitle('Claim your name', 'Pay and get paid by it, anywhere on fliq'),
          const SizedBox(height: 34),
          _NameCapsule(state: state),
          const SizedBox(height: 16),
          AnimatedSwitcher(
            duration: tintChange,
            child: Text(
              _hint(state),
              key: ValueKey(_hint(state)),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.colors.textSecondary),
            ),
          ),
          AnimatedSize(
            duration: tintChange,
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: state.suggestions.isEmpty
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: 18),
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final suggestion in state.suggestions)
                          _Suggestion(text: suggestion, onTap: state.isWorking ? null : () => cubit.pick(suggestion)),
                      ],
                    ),
                  ),
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              children: [
                AnimatedSwitcher(
                  duration: tintChange,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: ScaleTransition(scale: Tween(begin: 0.9, end: 1.0).animate(animation), child: child),
                  ),
                  child: _StatusChip(key: ValueKey(state.status), status: state.status),
                ),
                const Spacer(),
                Pressable(
                  scale: 0.96,
                  onTap: state.canClaim ? cubit.claim : null,
                  child: state.isWorking
                      ? ChipLabel(text: 'Claiming', color: context.colors.textMuted, working: true)
                      : ChipLabel(
                          text: 'Continue',
                          icon: Icons.chevron_right_rounded,
                          color: state.canClaim ? context.colors.confirmed : context.colors.textTertiary,
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _hint(ClaimNameState state) {
    if (state.isWorking) return 'Creating your account. This can take up to a minute.';
    return switch (state.status) {
      NameStatus.invalid || NameStatus.taken => 'Letters, digits and hyphens, up to ${FliqName.maxLength}',
      NameStatus.checking => ' ',
      _ => 'Free · yours for life · one tap to claim',
    };
  }
}

class _NameCapsule extends StatefulWidget {
  const _NameCapsule({required this.state});

  final ClaimNameState state;

  @override
  State<_NameCapsule> createState() => _NameCapsuleState();
}

class _NameCapsuleState extends State<_NameCapsule> {
  late final _controller = TextEditingController(text: widget.state.text);

  @override
  void didUpdateWidget(_NameCapsule old) {
    super.didUpdateWidget(old);
    final text = widget.state.text;
    if (_controller.text.toLowerCase().replaceFirst('@', '').trim() != text) {
      _controller.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final cubit = context.read<ClaimNameCubit>();
    final target = switch (state.status) {
      NameStatus.available => context.colors.confirmed,
      NameStatus.taken || NameStatus.invalid => context.colors.danger,
      _ => context.colors.textPrimary.withValues(alpha: 0.35),
    };
    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: target),
      duration: ClaimNameStep.tintChange,
      curve: Curves.easeInOut,
      builder: (context, tint, _) => Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            left: -14,
            right: -14,
            top: -14,
            bottom: -14,
            child: IgnorePointer(
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 46, sigmaY: 46, tileMode: TileMode.decal),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: DecoratedBox(
                    decoration: ShapeDecoration(color: tint!.withValues(alpha: 0.22), shape: const StadiumBorder()),
                  ),
                ),
              ),
            ),
          ),
          Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            alignment: Alignment.centerLeft,
            decoration: ShapeDecoration(color: context.colors.ink(0x0F), shape: const StadiumBorder()),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '@',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: context.colors.textPrimary.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(width: 2),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    autofocus: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    enabled: !state.isWorking,
                    keyboardType: TextInputType.visiblePassword,
                    textInputAction: TextInputAction.done,
                    maxLength: FliqName.maxLength,
                    onChanged: cubit.textChanged,
                    onSubmitted: (_) => cubit.claim(),
                    cursorColor: context.colors.textPrimary,
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.26,
                      color: context.colors.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: 'yourname',
                      hintStyle: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.26,
                        color: context.colors.textDisabled,
                      ),
                      counterText: '',
                      filled: false,
                      isCollapsed: true,
                      contentPadding: EdgeInsets.zero,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned.fill(child: TravellingBorder(tint: tint)),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({super.key, required this.status});

  final NameStatus status;

  @override
  Widget build(BuildContext context) => switch (status) {
    NameStatus.empty || NameStatus.invalid => const SizedBox(height: 40),
    NameStatus.checking => ChipLabel(
      text: 'Checking…',
      icon: Icons.hourglass_top_rounded,
      color: context.colors.textMuted,
    ),
    NameStatus.available => ChipLabel(
      text: 'Available',
      icon: Icons.check_circle_rounded,
      color: context.colors.confirmed,
    ),
    NameStatus.taken => ChipLabel(text: 'Taken', icon: Icons.cancel_rounded, color: context.colors.danger),
    NameStatus.unreachable => ChipLabel(
      text: "Can't check right now",
      icon: Icons.wifi_off_rounded,
      color: context.colors.warning,
    ),
  };
}

class _Suggestion extends StatelessWidget {
  const _Suggestion({required this.text, this.onTap});

  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      scale: 0.95,
      onTap: onTap,
      child: Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: ShapeDecoration(
          color: context.colors.glassFill,
          shape: StadiumBorder(side: BorderSide(color: context.colors.glassStroke)),
        ),
        child: Center(
          widthFactor: 1,
          child: Text(
            text,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.colors.textPrimary),
          ),
        ),
      ),
    );
  }
}
