import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/fliq_screen.dart';
import '../../../../core/widgets/grouped.dart';
import '../../../../core/widgets/pill.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../devices/domain/entities/device_session.dart';
import '../../../devices/domain/entities/this_phone.dart';
import '../../../devices/presentation/cubit/devices_cubit.dart';
import '../../../lock/presentation/cubit/app_lock_cubit.dart';
import '../../../lock/presentation/widgets/app_lock_settings.dart';
import '../../../recovery/domain/entities/ago.dart';
import '../../../recovery/domain/entities/passkey.dart';
import '../../../recovery/presentation/cubit/backup_cubit.dart';
import '../../../recovery/presentation/screens/backup_screen.dart';

/// Settings > Security, one screen as on the iPhone: the passkeys, the backup, what can move the money, the app
/// lock, sending, and every device signed in. Settings' Passkeys and Devices rows both open it.
class SecurityScreen extends StatelessWidget {
  const SecurityScreen({super.key, this.now});

  final DateTime Function()? now;

  /// Needs a [BackupCubit], a [DevicesCubit] and an [AppLockCubit] above [context].
  static Future<void> open(BuildContext context) {
    final backup = context.read<BackupCubit>();
    final devices = context.read<DevicesCubit>();
    final lock = context.read<AppLockCubit>();
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MultiBlocProvider(
          providers: [
            BlocProvider.value(value: backup),
            BlocProvider.value(value: devices),
            BlocProvider.value(value: lock),
          ],
          child: const SecurityScreen(),
        ),
      ),
    );
  }

  /// On Android a passkey that syncs lives in Google Password Manager.
  static String passkeyTitle(Passkey passkey) =>
      passkey.transports.contains('hybrid') ? 'Google Password Manager passkey' : 'Passkey on this device';

  static String passkeyDetail(Passkey passkey, {DateTime? now}) {
    final made = 'Made ${Ago.date(passkey.createdAt)}';
    final used = passkey.lastUsedAt;
    return used == null ? made : '$made · used ${Ago.of(used, now: now)}';
  }

  static String thisPhoneNote(ThisPhone phone) => switch (phone) {
    ThisPhone.active => 'Asks for your fingerprint or screen lock every time',
    ThisPhone.notSetUp => 'Your passkey approves it once, on your next send',
    ThisPhone.unavailable => 'Sends from this phone use your passkey',
  };

  static String sessionNote(DeviceSession session, {DateTime? now}) =>
      session.current ? 'This device · active now' : 'Last active ${Ago.of(session.lastActiveAt, now: now)}';

  @override
  Widget build(BuildContext context) {
    final backup = context.watch<BackupCubit>().state;
    final devices = context.watch<DevicesCubit>().state;
    final cubit = context.read<DevicesCubit>();
    final passkeys = backup.passkeys;
    final sessions = devices.sessions;
    final at = now?.call();
    return FliqScreen(
      title: 'Security',
      body: RefreshIndicator(
        onRefresh: () async => (await Future.wait([context.read<BackupCubit>().load(), cubit.load()])),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            const SectionLabel('Passkeys'),
            GroupCard(
              children: [
                if (passkeys == null || passkeys.isEmpty)
                  _Placeholder(
                    passkeys == null
                        ? (backup.loaded ? "We couldn't load your passkeys. Pull down to try again." : 'Loading')
                        : 'No passkey yet. You signed in with email.',
                  )
                else
                  for (final passkey in passkeys)
                    _Row(
                      icon: 'person.badge.key',
                      title: passkeyTitle(passkey),
                      note: passkeyDetail(passkey, now: at),
                      trailing: const Pill('Active'),
                    ),
              ],
            ),
            const SectionLabel('Backup'),
            GroupCard(
              children: [
                LinkRow(
                  icon: 'arrow.counterclockwise',
                  title: 'Account backup',
                  onTap: () => BackupScreen.open(context),
                ),
              ],
            ),
            if (devices.thisPhone case final phone?) ...[
              const SectionLabel('Can move your money'),
              GroupCard(
                children: [
                  _Row(
                    icon: 'iphone',
                    title: 'This phone',
                    note: thisPhoneNote(phone),
                    trailing: switch (phone) {
                      ThisPhone.active => _TextAction(
                        'Turn off',
                        color: context.colors.danger,
                        onTap: devices.isWorking ? null : () => _confirmTurnOff(context, cubit),
                      ),
                      ThisPhone.notSetUp => _TextAction('Set up', onTap: devices.isWorking ? null : cubit.setUp),
                      ThisPhone.unavailable => null,
                    },
                  ),
                ],
              ),
            ],
            const AppLockSettings(),
            const SectionLabel('Devices and sessions'),
            GroupCard(
              children: [
                if (sessions == null || sessions.isEmpty)
                  _Placeholder(
                    sessions == null
                        ? (devices.loaded ? "We couldn't load your devices. Pull down to try again." : 'Loading')
                        : 'Only this phone',
                  )
                else
                  for (final session in sessions)
                    _Row(
                      title: session.device,
                      note: sessionNote(session, now: at),
                      trailing: session.current
                          ? const _Dot()
                          : _TextAction(
                              'Sign out',
                              color: context.colors.danger,
                              onTap: devices.isWorking ? null : () => _confirmSignOut(context, cubit, session),
                            ),
                    ),
              ],
            ),
            if (devices.message case final message?)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
                child: Text(message, style: TextStyle(fontSize: 12, color: context.colors.warning)),
              ),
          ],
        ),
      ),
    );
  }

  void _confirmTurnOff(BuildContext context, DevicesCubit cubit) => _confirm(
    context,
    title: 'Turn off sending from this phone?',
    detail: 'Its key is deleted. Sends from this phone ask for your passkey again, and you can set it up any time.',
    action: 'Turn off',
    onConfirm: cubit.turnOff,
  );

  void _confirmSignOut(BuildContext context, DevicesCubit cubit, DeviceSession session) => _confirm(
    context,
    title: 'Sign out ${session.device}?',
    action: 'Sign out',
    onConfirm: () => cubit.signOut(session),
  );

  void _confirm(
    BuildContext context, {
    required String title,
    required String action,
    required Future<void> Function() onConfirm,
    String? detail,
  }) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
              if (detail != null) ...[
                const SizedBox(height: 6),
                Text(detail, style: TextStyle(fontSize: 15, color: context.colors.textSecondary)),
              ],
              const SizedBox(height: 20),
              PrimaryButton(
                label: action,
                onPressed: () {
                  Navigator.of(sheet).pop();
                  unawaited(onConfirm());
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

class _Row extends StatelessWidget {
  const _Row({required this.title, this.icon, this.note, this.trailing});

  final String? icon;
  final String title;
  final String? note;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 52),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    child: Row(
      children: [
        if (icon != null) ...[FliqIcon(icon!, size: 22, color: context.colors.textPrimary), const SizedBox(width: 12)],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(fontSize: 15, color: context.colors.textPrimary)),
              if (note != null) ...[
                const SizedBox(height: 2),
                Text(note!, style: TextStyle(fontSize: 13, color: context.colors.textSecondary)),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 12), trailing!],
      ],
    ),
  );
}

class _Placeholder extends StatelessWidget {
  const _Placeholder(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 52),
    alignment: Alignment.centerLeft,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    child: Text(text, style: TextStyle(fontSize: 15, color: context.colors.textSecondary)),
  );
}

class _TextAction extends StatelessWidget {
  const _TextAction(this.label, {required this.onTap, this.color});

  final String label;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        label,
        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: color ?? context.colors.textPrimary),
      ),
    ),
  );
}

class _Dot extends StatelessWidget {
  const _Dot();

  @override
  Widget build(BuildContext context) => Container(
    width: 6,
    height: 6,
    decoration: BoxDecoration(color: context.colors.confirmed, shape: BoxShape.circle),
  );
}
