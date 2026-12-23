import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/chip_label.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/person_avatar.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../invite/presentation/cubit/invite_code_cubit.dart';
import '../cubit/claim_name_cubit.dart';
import 'onboarding_text.dart';

/// After the name: who invited you. Skipping is one tap; the code can still be added later from Invite friends.
/// Matches the iPhone's InviteCodeView.
class InviteStep extends StatefulWidget {
  const InviteStep({super.key});

  @override
  State<InviteStep> createState() => _InviteStepState();
}

class _InviteStepState extends State<InviteStep> {
  late final _text = TextEditingController(text: context.read<InviteCodeCubit>().state.text);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  /// A refusal is not worth stopping sign-up for: the screen says why, and Skip is right there.
  Future<void> _save() async {
    final saved = await context.read<InviteCodeCubit>().save();
    if (saved && mounted) context.read<ClaimNameCubit>().toProfile();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final state = context.watch<InviteCodeCubit>().state;
    final claim = context.read<ClaimNameCubit>();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Semantics(
              button: true,
              label: 'Skip',
              child: Pressable(
                onTap: claim.toProfile,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 10),
                  child: Text('Skip', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                ),
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 36),
                  const OnboardingTitle(
                    'Did a friend invite you?',
                    'Add their name and you both get points after your first \$5',
                  ),
                  const SizedBox(height: 34),
                  _CodeField(controller: _text, state: state, onSubmit: _save),
                  const SizedBox(height: 16),
                  SizedBox(height: 40, child: _Status(state: state)),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 14),
            child: Row(
              children: [
                ChipLabel(text: 'Optional', color: c.textSecondary),
                const Spacer(),
                Semantics(
                  button: true,
                  enabled: state.canSave,
                  label: 'Continue',
                  child: Pressable(
                    onTap: state.canSave ? () => unawaited(_save()) : null,
                    child: state.isSaving
                        ? ChipLabel(text: 'Saving', color: c.textMuted, working: true)
                        : ChipLabel(
                            text: 'Continue',
                            icon: 'chevron.right',
                            color: state.canSave ? c.confirmed : c.textTertiary,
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

class _CodeField extends StatelessWidget {
  const _CodeField({required this.controller, required this.state, required this.onSubmit});

  final TextEditingController controller;
  final InviteCodeState state;
  final Future<void> Function() onSubmit;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final cubit = context.read<InviteCodeCubit>();
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 22),
      decoration: ShapeDecoration(color: c.field, shape: const StadiumBorder()),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Text(
              '@',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: c.textPrimary.withValues(alpha: 0.7)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Semantics(
              label: "Friend's name",
              child: TextField(
                controller: controller,
                autofocus: state.text.isEmpty,
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: TextInputAction.done,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: c.textPrimary),
                decoration: InputDecoration(
                  hintText: 'friend',
                  hintStyle: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: c.textTertiary),
                  border: InputBorder.none,
                  isCollapsed: true,
                ),
                onChanged: cubit.textChanged,
                onSubmitted: (_) => unawaited(onSubmit()),
              ),
            ),
          ),
          if (state.text.isNotEmpty)
            Semantics(
              button: true,
              label: 'Clear',
              child: GestureDetector(
                onTap: () {
                  controller.clear();
                  cubit.textChanged('');
                },
                child: FliqIcon('xmark.circle.fill', size: 18, color: c.textTertiary),
              ),
            ),
        ],
      ),
    );
  }
}

class _Status extends StatelessWidget {
  const _Status({required this.state});

  final InviteCodeState state;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (state.problem case final problem?) {
      return ChipLabel(text: problem, icon: 'exclamationmark.circle', color: c.warning);
    }
    return switch (state.status) {
      InviteCodeStatus.empty || InviteCodeStatus.invalid => const SizedBox.shrink(),
      InviteCodeStatus.checking => ChipLabel(text: 'Looking…', icon: 'hourglass', color: c.textMuted),
      InviteCodeStatus.found || InviteCodeStatus.saved => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: ShapeDecoration(color: c.confirmed.withValues(alpha: 0.14), shape: const StadiumBorder()),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PersonAvatar(name: state.inviter!.shownName, photoUrl: state.inviter!.photoUrl, size: 24),
            const SizedBox(width: 8),
            Text(
              '${state.inviter!.shownName} invited you',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.confirmed),
            ),
          ],
        ),
      ),
      InviteCodeStatus.unknown => ChipLabel(
        text: 'No one on fliq has that name',
        icon: 'xmark.circle.fill',
        color: c.danger,
      ),
      InviteCodeStatus.unreachable => ChipLabel(
        text: "Can't check right now",
        icon: 'wifi.exclamationmark',
        color: c.warning,
      ),
    };
  }
}
