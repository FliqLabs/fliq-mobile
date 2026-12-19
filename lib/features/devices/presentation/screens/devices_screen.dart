import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fact_rows.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/fliq_screen.dart';
import '../../../../core/widgets/grouped.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../recovery/domain/entities/ago.dart';
import '../../domain/entities/device_session.dart';
import '../../domain/entities/this_phone.dart';
import '../cubit/devices_cubit.dart';

/// Settings > Devices and sessions: what can move the money, and every phone or browser signed in to the account.
class DevicesScreen extends StatelessWidget {
  const DevicesScreen({super.key, this.now});

  final DateTime Function()? now;

  static Future<void> open(BuildContext context) {
    final cubit = context.read<DevicesCubit>();
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(value: cubit, child: const DevicesScreen()),
      ),
    );
  }

  static String thisPhoneNote(ThisPhone? phone) => switch (phone) {
    ThisPhone.active => 'Asks for your fingerprint or screen lock every time',
    ThisPhone.notSetUp => 'Your passkey approves it once, on your next send',
    ThisPhone.unavailable => 'Sends from this phone use your passkey',
    null => ' ',
  };

  static String sessionNote(DeviceSession session, {DateTime? now}) =>
      session.current ? 'This device · active now' : 'Last active ${Ago.of(session.lastActiveAt, now: now)}';

  @override
  Widget build(BuildContext context) => BlocBuilder<DevicesCubit, DevicesState>(
    builder: (context, state) {
      final cubit = context.read<DevicesCubit>();
      final sessions = state.sessions;
      return FliqScreen(
        title: 'Devices and sessions',
        body: RefreshIndicator(
          onRefresh: cubit.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              const SectionLabel('Can move your money'),
              GroupCard(
                children: [
                  const _Row(
                    icon: 'person.badge.key',
                    title: 'Your passkey',
                    note: 'Approves sends from any phone it is saved on',
                  ),
                  if (state.thisPhone != null)
                    _Row(
                      icon: 'iphone',
                      title: 'This phone',
                      note: thisPhoneNote(state.thisPhone),
                      trailing: switch (state.thisPhone!) {
                        ThisPhone.active => _TextAction(
                          'Turn off',
                          color: context.colors.danger,
                          onTap: state.isWorking ? null : () => _confirmTurnOff(context, cubit),
                        ),
                        ThisPhone.notSetUp => _TextAction('Set up', onTap: state.isWorking ? null : cubit.setUp),
                        ThisPhone.unavailable => null,
                      },
                    ),
                ],
              ),
              const SectionLabel('Signed in'),
              GroupCard(
                children: [
                  if (sessions == null || sessions.isEmpty)
                    _Row(
                      title: sessions == null
                          ? (state.loaded ? "We couldn't load your devices. Pull down to try again." : 'Loading')
                          : 'Only this phone',
                    )
                  else
                    for (final session in sessions)
                      _Row(
                        title: session.device,
                        note: sessionNote(session, now: now?.call()),
                        trailing: session.current
                            ? const _Dot()
                            : _TextAction(
                                'Sign out',
                                color: context.colors.danger,
                                onTap: state.isWorking ? null : () => _confirmSignOut(context, cubit, session),
                              ),
                      ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
                child: Text(
                  "Sign out a phone you no longer have. It can't open fliq or start a send after that.",
                  style: TextStyle(fontSize: 12, color: context.colors.textTertiary),
                ),
              ),
              if (state.message case final message?) WarningText(message),
            ],
          ),
        ),
      );
    },
  );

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
    detail: 'It will need your passkey to sign in again.',
    action: 'Sign out',
    onConfirm: () => cubit.signOut(session),
  );

  void _confirm(
    BuildContext context, {
    required String title,
    required String detail,
    required String action,
    required Future<void> Function() onConfirm,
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
              const SizedBox(height: 6),
              Text(detail, style: TextStyle(fontSize: 15, color: context.colors.textSecondary)),
              const SizedBox(height: 20),
              PrimaryButton(
                label: action,
                onPressed: () {
                  Navigator.of(sheet).pop();
                  onConfirm();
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
        if (icon != null) ...[FliqIcon(icon!, size: 22), const SizedBox(width: 12)],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  color: note == null && icon == null ? context.colors.textSecondary : null,
                ),
              ),
              if (note != null) ...[
                const SizedBox(height: 2),
                Text(note!, style: TextStyle(fontSize: 13, color: context.colors.textSecondary)),
              ],
            ],
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

class _TextAction extends StatelessWidget {
  const _TextAction(this.label, {required this.onTap, this.color});

  final String label;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onTap,
    style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10), minimumSize: const Size(0, 36)),
    child: Text(
      label,
      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: color ?? context.colors.textPrimary),
    ),
  );
}

class _Dot extends StatelessWidget {
  const _Dot();

  @override
  Widget build(BuildContext context) => Container(
    width: 6,
    height: 6,
    margin: const EdgeInsets.symmetric(horizontal: 10),
    decoration: BoxDecoration(color: context.colors.confirmed, shape: BoxShape.circle),
  );
}
