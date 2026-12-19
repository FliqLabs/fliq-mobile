import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fact_rows.dart';
import '../../../../core/widgets/fliq_screen.dart';
import '../../../../core/widgets/grouped.dart';

/// Settings > Account backup. On Android the backup is the passkey in Google Password Manager, which reaches a new
/// phone only when Google sync is on. The API can't tell whether a passkey is synced yet, so this screen never claims
/// the account is backed up: it says how to check, and what to do if the phone is lost.
class BackupScreen extends StatelessWidget {
  const BackupScreen({super.key});

  static Future<void> open(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const BackupScreen()));

  @override
  Widget build(BuildContext context) => FliqScreen(
    title: 'Account backup',
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        StatusHeader(
          icon: Icons.key_outlined,
          color: context.colors.textPrimary,
          title: 'Your passkey is your backup',
          detail: "fliq's passkey is saved in Google Password Manager. It follows you to a new phone only if sync is on for your Google account.",
        ),
        const SectionLabel('Check it is backed up'),
        const FactGroup(
          facts: [
            (Icons.settings_outlined, 'Open Settings > Google > Password Manager on this phone.'),
            (
              Icons.manage_search_rounded,
              'Look for fliq.cash in the list. On some phones it is under Settings > Passwords & accounts.',
            ),
            (Icons.sync_rounded, 'Make sure sync is on for the Google account it is saved to.'),
          ],
        ),
        const SectionLabel('If you lose this phone'),
        const FactGroup(
          facts: [
            (
              Icons.smartphone_rounded,
              'On a new phone with the same Google account, open fliq and sign in with your passkey. Your balance is there.',
            ),
            (Icons.lock_reset_rounded, 'Your money stays put meanwhile. Nothing can leave without your passkey.'),
            (
              Icons.warning_amber_rounded,
              'If your passkey was not synced, nobody can reach your balance, not even fliq.',
            ),
          ],
        ),
        const SectionLabel('Keep it safe'),
        const FactGroup(
          facts: [
            (
              Icons.lock_outline_rounded,
              'Keep your Google account safe. Someone who gets into your Google Password Manager could reach your money.',
            ),
          ],
        ),
      ],
    ),
  );
}
