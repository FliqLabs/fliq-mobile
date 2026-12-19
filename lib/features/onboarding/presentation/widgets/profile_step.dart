import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/chip_label.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/pressable.dart';
import '../cubit/claim_name_cubit.dart';
import 'onboarding_text.dart';

class ProfileStep extends StatelessWidget {
  const ProfileStep({super.key, required this.state});

  final ClaimNameState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ClaimNameCubit>();
    final handle = state.claimedHandle;
    final account = state.claimed?.fliqName;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Pressable(
              onTap: cubit.toOwnAccount,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4, vertical: 10),
                child: Text('Skip', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 8),
                  if (handle != null) ...[_Yours(handle: handle), const SizedBox(height: 14)],
                  const OnboardingTitle('Add a face to it', 'People you pay see this next to your name'),
                  const SizedBox(height: 40),
                  const _Avatar(),
                  const SizedBox(height: 14),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Opacity(opacity: 0.5, child: ChipLabel(text: 'Take a photo')),
                      SizedBox(width: 8),
                      Opacity(opacity: 0.5, child: ChipLabel(text: 'Choose from library')),
                    ],
                  ),
                  const SizedBox(height: 36),
                  _Card(
                    rows: [
                      _Row(
                        label: 'Name',
                        child: _Field(
                          hint: 'Your name',
                          initial: state.displayName,
                          bold: true,
                          capitalization: TextCapitalization.words,
                          onChanged: cubit.displayNameChanged,
                        ),
                      ),
                      _Row(
                        label: 'What you do',
                        child: _Field(
                          hint: 'Optional',
                          initial: state.occupation,
                          capitalization: TextCapitalization.sentences,
                          onChanged: cubit.occupationChanged,
                        ),
                      ),
                      _Row(
                        label: 'Account',
                        child: Text(
                          account ?? 'Assigned when you claim a name',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontFamily: 'monospace',
                            color: account == null ? context.colors.textTertiary : context.colors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 14),
            child: Row(
              children: [
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: ChipLabel(
                      text: 'Photo stays on your device until you save',
                      color: context.colors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Pressable(
                  scale: 0.96,
                  onTap: cubit.toOwnAccount,
                  child: ChipLabel(
                    text: 'Continue',
                    icon: 'chevron.right',
                    color: context.colors.confirmed,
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

class _Yours extends StatelessWidget {
  const _Yours({required this.handle});

  final String handle;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.6, end: 1),
      duration: const Duration(milliseconds: 500),
      curve: Curves.elasticOut,
      builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
      child: Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: ShapeDecoration(
          color: context.colors.confirmed.withValues(alpha: 0.14),
          shape: const StadiumBorder(),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 15,
              height: 15,
              decoration: BoxDecoration(color: context.colors.confirmed, shape: BoxShape.circle),
              child: FliqIcon('checkmark', size: 11, color: context.colors.canvas),
            ),
            const SizedBox(width: 6),
            Text(
              '@$handle is yours',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: context.colors.confirmed),
            ),
          ],
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar();

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 128,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            left: -16,
            right: -16,
            top: -16,
            bottom: -16,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 30, sigmaY: 30, tileMode: TileMode.decal),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: context.colors.confirmed.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: context.colors.surfaceRaised,
              shape: BoxShape.circle,
              border: Border.all(color: context.colors.textPrimary.withValues(alpha: 0.14), width: 2),
            ),
            alignment: Alignment.center,
            child: FliqIcon('person.fill', size: 70, color: context.colors.textTertiary),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: context.colors.inverse,
                shape: BoxShape.circle,
                border: Border.all(color: context.colors.groundRing, width: 3),
              ),
              child: FliqIcon('camera', size: 17, color: context.colors.onInverse),
            ),
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.rows});

  final List<_Row> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.colors.textPrimary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.colors.textPrimary.withValues(alpha: 0.08)),
      ),
      child: Column(
        children: [
          for (final (index, row) in rows.indexed) ...[
            if (index > 0) Divider(height: 1, thickness: 1, color: context.colors.textPrimary.withValues(alpha: 0.08)),
            row,
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(label, style: TextStyle(fontSize: 13, color: context.colors.textSecondary)),
          ),
          const SizedBox(width: 12),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.hint,
    required this.initial,
    required this.onChanged,
    this.bold = false,
    this.capitalization = TextCapitalization.none,
  });

  final String hint;
  final String initial;
  final ValueChanged<String> onChanged;
  final bool bold;
  final TextCapitalization capitalization;

  @override
  Widget build(BuildContext context) {
    final weight = bold ? FontWeight.w600 : FontWeight.w400;
    return TextFormField(
      initialValue: initial,
      onChanged: onChanged,
      textCapitalization: capitalization,
      cursorColor: context.colors.textPrimary,
      style: TextStyle(fontSize: 15, fontWeight: weight, color: context.colors.textPrimary),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(fontSize: 15, fontWeight: weight, color: context.colors.textTertiary),
        filled: false,
        isCollapsed: true,
        contentPadding: EdgeInsets.zero,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
      ),
    );
  }
}
