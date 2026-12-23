import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/appearance.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/fliq_screen.dart';
import '../../../../core/widgets/grouped.dart';
import '../../../../core/widgets/institution_logo.dart';
import '../../../../core/widgets/person_avatar.dart';
import '../../../../core/widgets/pill.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../auth/domain/entities/user.dart';
import '../../../auth/presentation/bloc/session_cubit.dart';
import '../../../cash_out/domain/entities/payout_country.dart';
import '../../../cash_out/presentation/widgets/country_flag.dart';
import '../../../devices/presentation/cubit/devices_cubit.dart';
import '../../../invite/domain/entities/referral.dart';
import '../../../invite/presentation/cubit/invite_cubit.dart';
import '../../../limits/presentation/cubit/daily_limit_cubit.dart';
import '../../../limits/presentation/screens/daily_limit_screen.dart';
import '../../../limits/presentation/widgets/limits_settings.dart';
import '../../../plan/presentation/cubit/plan_cubit.dart';
import '../../../plan/presentation/screens/plus_sheet.dart';
import '../../../recovery/presentation/cubit/backup_cubit.dart';
import '../cubit/settings_cubit.dart';
import '../widgets/custody_sheet.dart';
import '../widgets/edit_avatar_sheet.dart';
import '../widgets/live_rates_sheet.dart';
import 'accounts_screen.dart';
import 'notifications_screen.dart';
import 'security_screen.dart';

/// Settings, row for row as on the iPhone: the profile card, then Account, Plan and friends, Limits, Security and
/// Others. The Agents row is left out: agents pay from the old vault account, which dollar accounts don't have.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final own = context.watch<SettingsCubit>().state.ownBank;
    final user = switch (context.watch<SessionCubit>().state) {
      SignedIn(:final user) => user,
      _ => null,
    };
    final country = user?.homeCurrency == 'KES' ? PayoutCountry.ke : PayoutCountry.ng;
    return FliqScreen(
      title: 'Settings',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
        children: [
          _Profile(user: user),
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
              InfoRow(
                icon: 'globe',
                title: 'Home currency',
                value: country.currency,
                mark: CountryFlag(country: country, size: 20),
              ),
              LinkRow(icon: 'bell', title: 'Notifications', onTap: () => NotificationsScreen.open(context)),
            ],
          ),
          const SectionLabel('Plan and friends'),
          const _PlanAndFriends(),
          const SectionLabel('Limits'),
          GroupCard(
            children: [
              LinkRow(
                icon: 'chart.pie',
                title: 'Your daily limit',
                value: _dailyLimitLabel(context),
                onTap: () => DailyLimitScreen.open(context),
              ),
            ],
          ),
          const SectionLabel('Security'),
          GroupCard(
            children: [
              LinkRow(
                icon: 'person.badge.key',
                title: 'Passkeys',
                value: _passkeyLabel(context),
                onTap: () => SecurityScreen.open(context),
              ),
              LinkRow(
                icon: 'iphone',
                title: 'Devices and sessions',
                value: _devicesLabel(context),
                onTap: () => SecurityScreen.open(context),
              ),
              LinkRow(icon: 'lock', title: 'How your money is held', onTap: () => CustodySheet.show(context)),
            ],
          ),
          const SectionLabel('Others'),
          GroupCard(
            children: [
              LinkRow(icon: 'arrow.left.arrow.right', title: 'Live rates', onTap: () => LiveRatesSheet.show(context)),
              const _AppearanceRow(),
              LinkRow(
                icon: 'rectangle.portrait.and.arrow.right',
                title: 'Sign out',
                onTap: () => _confirmSignOut(context),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String? _dailyLimitLabel(BuildContext context) => LimitsSettings.label(context.watch<DailyLimitCubit>().state);

  /// The phone this is, once there are passkeys, or how many there are.
  static String? _passkeyLabel(BuildContext context) {
    final passkeys = context.watch<BackupCubit>().state.passkeys;
    if (passkeys == null || passkeys.isEmpty) return null;
    final sessions = context.watch<DevicesCubit>().state.sessions ?? const [];
    return sessions.where((session) => session.current).firstOrNull?.device ?? '${passkeys.length} on this account';
  }

  static String? _devicesLabel(BuildContext context) {
    final sessions = context.watch<DevicesCubit>().state.sessions;
    return sessions == null || sessions.isEmpty ? null : '${sessions.length} signed in';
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

/// fliq Plus, once the server is handing out covered sends, and Invite friends with what inviting has earned.
class _PlanAndFriends extends StatelessWidget {
  const _PlanAndFriends();

  static String? inviteLabel(ReferralOverview? referrals) {
    if (referrals == null || !referrals.enabled) return null;
    return referrals.totalPoints > 0
        ? Points.label(referrals.totalPoints)
        : 'Earn ${Points.label(referrals.inviterPoints)} a friend';
  }

  @override
  Widget build(BuildContext context) {
    final plan = PlanCubit.maybeOf(context) == null ? null : context.watch<PlanCubit>().state.overview;
    final referrals = context.watch<InviteCubit>().state.overview;
    return GroupCard(
      children: [
        if (plan != null && plan.enabled)
          LinkRow(
            icon: 'sparkles',
            iconColor: context.colors.warning,
            title: 'fliq Plus',
            value: plan.settingsLabel,
            onTap: () => PlusSheet.show(context),
          ),
        LinkRow(
          icon: 'person.fill',
          title: 'Invite friends',
          value: inviteLabel(referrals),
          onTap: () => unawaited(context.push(Routes.invite)),
        ),
      ],
    );
  }
}

class _Profile extends StatelessWidget {
  const _Profile({required this.user});

  final User? user;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final name = user?.displayName ?? user?.fliqName ?? 'f';
    final handle = user?.fliqName == null ? null : '@${user!.fliqName}';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: ShapeDecoration(
        color: c.glassFill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: c.glassStroke),
        ),
      ),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: 'Edit avatar',
            excludeSemantics: true,
            child: Pressable(
              onTap: () => EditAvatarSheet.show(context),
              child: SizedBox.square(
                dimension: 64,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    PersonAvatar(name: name, photoUrl: user?.photoUrl, size: 64),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: c.inverse,
                          shape: BoxShape.circle,
                          border: Border.all(color: c.surface, width: 2),
                        ),
                        child: Center(child: FliqIcon('camera', size: 12, color: c.onInverse)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user?.displayName ?? 'Your profile',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w600, color: c.textPrimary),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    handle ?? 'No fliq name yet',
                    maxLines: 1,
                    style: TextStyle(fontSize: 13, fontFamily: 'monospace', color: c.textSecondary),
                  ),
                ),
              ],
            ),
          ),
          if (user?.verified ?? false) ...[const SizedBox(width: 12), const Pill('Verified')],
        ],
      ),
    );
  }
}

/// System, Light or Dark in a menu, like Cash App and Revolut. It applies the moment it is picked.
class _AppearanceRow extends StatelessWidget {
  const _AppearanceRow();

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<AppearanceCubit>();
    final c = context.colors;
    return Semantics(
      button: true,
      label: 'Appearance, ${cubit.state.label}',
      excludeSemantics: true,
      child: PopupMenuButton<Appearance>(
        key: const ValueKey('appearance-menu'),
        initialValue: cubit.state,
        color: c.surfaceRaised,
        position: PopupMenuPosition.under,
        onSelected: cubit.choose,
        itemBuilder: (_) => [
          for (final appearance in Appearance.values)
            PopupMenuItem(
              key: ValueKey('appearance-${appearance.name}'),
              value: appearance,
              child: Text(appearance.label, style: TextStyle(color: c.textPrimary)),
            ),
        ],
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              FliqIcon('circle.lefthalf.filled', size: 22, color: c.textPrimary),
              const SizedBox(width: 12),
              Expanded(
                child: Text('Appearance', style: TextStyle(fontSize: 15, color: c.textPrimary)),
              ),
              Text(cubit.state.label, style: TextStyle(fontSize: 13, color: c.textSecondary)),
              const SizedBox(width: 12),
              FliqIcon('chevron.up.chevron.down', size: 14, color: c.textTertiary),
            ],
          ),
        ),
      ),
    );
  }
}
