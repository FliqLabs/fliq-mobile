import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/grouped.dart';
import '../../domain/entities/lock_delay.dart';
import '../cubit/app_lock_cubit.dart';
import '../screens/new_passcode_screen.dart';
import 'biometric_icon.dart';

/// Settings' "App lock" and "Sending" groups, as on the iPhone's Security screen.
class AppLockSettings extends StatelessWidget {
  const AppLockSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final lock = context.watch<AppLockCubit>();
    final state = lock.state;
    final name = state.kind.name;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('App lock'),
        GroupCard(
          children: [
            _Row(
              icon: biometricIcon(state.kind),
              title: 'Lock with $name',
              trailing: Switch(
                value: state.usesBiometrics,
                activeTrackColor: context.colors.confirmed,
                activeThumbColor: Colors.white,
                onChanged: state.biometricsAvailable || state.usesBiometrics ? lock.useBiometrics : null,
              ),
            ),
            _Row(
              icon: 'lock',
              title: 'Passcode',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: state.hasPasscode
                    ? [
                        _TextAction('Change', onTap: () => _setPasscode(context, lock)),
                        _TextAction('Remove', color: context.colors.danger, onTap: lock.removePasscode),
                      ]
                    : [_TextAction('Set', onTap: () => _setPasscode(context, lock))],
              ),
            ),
            _Row(
              icon: 'timer',
              title: 'Lock',
              trailing: PopupMenuButton<LockDelay>(
                key: const ValueKey('lock-delay'),
                enabled: state.isEnabled,
                initialValue: state.delay,
                color: context.colors.surfaceRaised,
                onSelected: lock.setDelay,
                itemBuilder: (_) => [
                  for (final delay in LockDelay.values) PopupMenuItem(value: delay, child: Text(delay.title)),
                ],
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        state.delay.title,
                        style: TextStyle(
                          fontSize: 15,
                          color: state.isEnabled ? context.colors.textSecondary : context.colors.textDisabled,
                        ),
                      ),
                      const SizedBox(width: 4),
                      FliqIcon(
                        'chevron.up.chevron.down',
                        size: 18,
                        color: state.isEnabled ? context.colors.textSecondary : context.colors.textDisabled,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        if (!state.biometricsAvailable && !state.usesBiometrics)
          const _Note('Add a fingerprint or face in your phone settings to lock fliq with it, or set a passcode.'),
        const SectionLabel('Sending'),
        GroupCard(
          children: [
            _Row(
              title: '${name[0].toUpperCase()}${name.substring(1)} to send',
              trailing: Text('Always on', style: TextStyle(fontSize: 15, color: context.colors.textSecondary)),
            ),
          ],
        ),
        _Note('Nothing leaves your balance without your $name or screen lock.'),
      ],
    );
  }

  void _setPasscode(BuildContext context, AppLockCubit lock) {
    final navigator = Navigator.of(context);
    NewPasscodeScreen.open(
      context,
      onSet: (digits) async {
        await lock.setPasscode(digits);
        navigator.pop();
      },
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.title, required this.trailing, this.icon});

  final String? icon;
  final String title;
  final Widget trailing;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 52),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    child: Row(
      children: [
        if (icon != null) ...[FliqIcon(icon!, size: 22, color: context.colors.textPrimary), const SizedBox(width: 12)],
        Expanded(child: Text(title, style: const TextStyle(fontSize: 15))),
        trailing,
      ],
    ),
  );
}

class _TextAction extends StatelessWidget {
  const _TextAction(this.label, {required this.onTap, this.color});

  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onTap,
    style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10), minimumSize: const Size(0, 40)),
    child: Text(
      label,
      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: color ?? context.colors.textPrimary),
    ),
  );
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
    child: Text(text, style: TextStyle(fontSize: 12, color: context.colors.textTertiary)),
  );
}
