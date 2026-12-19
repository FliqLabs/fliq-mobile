import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/appearance.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/grouped.dart';
import '../../../../core/widgets/pressable.dart';

/// Settings' "Appearance" group: System, Light or Dark, shown directly and applied at once.
class AppearanceSettings extends StatelessWidget {
  const AppearanceSettings({super.key});

  static const _icons = {
    Appearance.system: 'circle.lefthalf.filled',
    Appearance.light: 'sun.max',
    Appearance.dark: 'moon',
  };

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<AppearanceCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('Appearance'),
        GroupCard(
          children: [
            for (final appearance in Appearance.values)
              _Choice(
                key: ValueKey('appearance-${appearance.name}'),
                icon: _icons[appearance]!,
                title: appearance.label,
                detail: appearance == Appearance.system ? 'Match your phone' : null,
                picked: cubit.state == appearance,
                onTap: () => cubit.choose(appearance),
              ),
          ],
        ),
      ],
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    super.key,
    required this.icon,
    required this.title,
    required this.picked,
    required this.onTap,
    this.detail,
  });

  final String icon;
  final String title;
  final String? detail;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: picked,
    button: true,
    child: Pressable(
      scale: 0.98,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            FliqIcon(icon, size: 22, color: context.colors.textPrimary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(title, style: TextStyle(fontSize: 15, color: context.colors.textPrimary)),
            ),
            if (detail != null) ...[
              Text(detail!, style: TextStyle(fontSize: 13, color: context.colors.textSecondary)),
              const SizedBox(width: 8),
            ],
            SizedBox.square(
              dimension: 20,
              child: picked ? FliqIcon('checkmark', size: 20, color: context.colors.textPrimary) : null,
            ),
          ],
        ),
      ),
    ),
  );
}
