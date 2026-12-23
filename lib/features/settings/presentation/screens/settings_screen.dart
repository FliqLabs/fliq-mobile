import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/format/names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_screen.dart';
import '../../../../core/widgets/grouped.dart';
import '../../../../core/widgets/institution_logo.dart';
import '../../../../core/widgets/person_avatar.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../auth/presentation/bloc/session_cubit.dart';
import '../../../devices/presentation/widgets/devices_row.dart';
import '../../../limits/presentation/widgets/limits_settings.dart';
import '../../../lock/presentation/widgets/app_lock_settings.dart';
import '../../../plan/presentation/cubit/plan_cubit.dart';
import '../../../plan/presentation/screens/plus_sheet.dart';
import '../../../recovery/presentation/widgets/security_settings.dart';
import '../cubit/settings_cubit.dart';
import '../widgets/appearance_settings.dart';
import 'accounts_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return FliqScreen(
      title: 'Settings',
      body: BlocBuilder<SettingsCubit, SettingsState>(
        builder: (context, state) {
          final own = state.ownBank;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
            children: [
              const _Profile(),
              const SectionLabel('Account'),
              GroupCard(
                children: [
                  LinkRow(
                    icon: 'building.columns',
                    title: 'Your bank account',
                    value: own == null ? 'Not added' : '${own.bankName} ···${own.last4}',
                    mark: own == null ? null : InstitutionLogo(name: own.bankName, logoKey: own.logoKey, size: 22),
                    onTap: () => AccountsScreen.open(context),
                  ),
                ],
              ),
              const _PlanSettings(),
              const LimitsSettings(),
              const SecuritySettings(more: [DevicesRow()]),
              const AppLockSettings(),
              const AppearanceSettings(),
              const SectionLabel('Others'),
              GroupCard(
                children: [
                  LinkRow(
                    icon: 'rectangle.portrait.and.arrow.right',
                    title: 'Sign out',
                    onTap: () => _confirmSignOut(context),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  void _confirmSignOut(BuildContext context) {
    final session = context.read<SessionCubit>();
    showModalBottomSheet<void>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Sign out of fliq on this phone?',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Text(
                'Your money stays in your account. You can sign back in with your passkey.',
                style: TextStyle(fontSize: 15, color: context.colors.textSecondary),
              ),
              const SizedBox(height: 20),
              PrimaryButton(
                label: 'Sign out',
                onPressed: () {
                  Navigator.of(sheet).pop();
                  session.signOut();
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

/// The fliq Plus row, once the server is handing out covered sends. Invite friends joins it, as on the iPhone.
class _PlanSettings extends StatelessWidget {
  const _PlanSettings();

  @override
  Widget build(BuildContext context) {
    if (PlanCubit.maybeOf(context) == null) return const SizedBox.shrink();
    final plan = context.watch<PlanCubit>().state.overview;
    if (plan == null || !plan.enabled) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('Plan and friends'),
        GroupCard(
          children: [
            LinkRow(
              icon: 'sparkles',
              iconColor: context.colors.warning,
              title: 'fliq Plus',
              value: plan.settingsLabel,
              onTap: () => PlusSheet.show(context),
            ),
          ],
        ),
      ],
    );
  }
}

class _Profile extends StatelessWidget {
  const _Profile();

  @override
  Widget build(BuildContext context) {
    final user = switch (context.watch<SessionCubit>().state) {
      SignedIn(:final user) => user,
      _ => null,
    };
    final name = user?.displayName ?? user?.fliqName;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: context.colors.surface, borderRadius: BorderRadius.circular(18)),
      child: Row(
        children: [
          PersonAvatar(name: name ?? 'f', photoUrl: user?.photoUrl, size: 64),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name == null ? 'Your profile' : Names.titleCase(name),
                  style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  user?.fliqName == null ? 'No fliq name yet' : '@${user!.fliqName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, fontFamily: 'monospace', color: context.colors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
