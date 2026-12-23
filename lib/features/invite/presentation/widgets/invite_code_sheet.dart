import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/chip_label.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/person_avatar.dart';
import '../../../../core/widgets/primary_button.dart';
import '../cubit/invite_code_cubit.dart';

/// A friend's code, typed or pasted, looked up as it is typed, then saved.
class InviteCodeSheet extends StatefulWidget {
  const InviteCodeSheet({super.key});

  static Future<void> show(BuildContext context, InviteCodeCubit cubit) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: context.colors.sheet,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
    builder: (_) => BlocProvider.value(value: cubit, child: const InviteCodeSheet()),
  );

  @override
  State<InviteCodeSheet> createState() => _InviteCodeSheetState();
}

class _InviteCodeSheetState extends State<InviteCodeSheet> {
  late final _text = TextEditingController(text: context.read<InviteCodeCubit>().state.text);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final saved = await context.read<InviteCodeCubit>().save();
    if (saved && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final state = context.watch<InviteCodeCubit>().state;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 8, 20, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Who invited you?',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: c.textPrimary),
          ),
          const SizedBox(height: 6),
          Text('Their fliq name, or the link they sent you.', style: TextStyle(fontSize: 14, color: c.textSecondary)),
          const SizedBox(height: 24),
          Container(
            height: 60,
            padding: const EdgeInsets.symmetric(horizontal: 22),
            decoration: ShapeDecoration(color: c.field, shape: const StadiumBorder()),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: Text(
                    '@',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary.withValues(alpha: 0.7),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Semantics(
                    label: "Friend's code",
                    child: TextField(
                      controller: _text,
                      autofocus: true,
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
                      onChanged: context.read<InviteCodeCubit>().textChanged,
                      onSubmitted: (_) => unawaited(_save()),
                    ),
                  ),
                ),
                if (state.text.isNotEmpty)
                  Semantics(
                    button: true,
                    label: 'Clear',
                    child: GestureDetector(
                      onTap: () {
                        _text.clear();
                        context.read<InviteCodeCubit>().textChanged('');
                      },
                      child: FliqIcon('xmark.circle.fill', size: 18, color: c.textTertiary),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(height: 40, child: _status(c, state)),
          const SizedBox(height: 24),
          PrimaryButton(
            label: state.isSaving ? 'Saving' : 'Save',
            isLoading: state.isSaving,
            onPressed: state.canSave ? () => unawaited(_save()) : null,
          ),
        ],
      ),
    );
  }

  Widget _status(FliqColors c, InviteCodeState state) {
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
