import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_screen.dart';
import '../../../../core/widgets/grouped.dart';
import '../../../../core/widgets/pill.dart';
import '../../domain/entities/ago.dart';
import '../../domain/entities/passkey.dart';
import '../cubit/backup_cubit.dart';

/// Settings > Passkeys: every passkey on the account, which one syncs, and when it was last used.
class PasskeysScreen extends StatelessWidget {
  const PasskeysScreen({super.key, this.now});

  final DateTime Function()? now;

  static Future<void> open(BuildContext context) {
    final cubit = context.read<BackupCubit>();
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(value: cubit, child: const PasskeysScreen()),
      ),
    );
  }

  static String name(Passkey passkey) => passkey.syncs ? 'Google Password Manager passkey' : 'Passkey on this device';

  static String detail(Passkey passkey, {DateTime? now}) {
    final made = 'Made ${Ago.date(passkey.createdAt)}';
    final used = passkey.lastUsedAt;
    return used == null ? made : '$made · used ${Ago.of(used, now: now)}';
  }

  @override
  Widget build(BuildContext context) => FliqScreen(
    title: 'Passkeys',
    body: BlocBuilder<BackupCubit, BackupState>(
      builder: (context, state) {
        final passkeys = state.passkeys;
        return RefreshIndicator(
          onRefresh: context.read<BackupCubit>().load,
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
                          ? (state.loaded ? "We couldn't load your passkeys. Pull down to try again." : 'Loading')
                          : 'No passkey yet. You signed in with email.',
                    )
                  else
                    for (final passkey in passkeys) _PasskeyRow(passkey: passkey, now: now?.call()),
                ],
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(4, 8, 4, 0),
                child: Text(
                  'Your passkey signs you in and approves every send. fliq never sees it.',
                  style: TextStyle(fontSize: 12, color: AppColors.textTertiary),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

class _PasskeyRow extends StatelessWidget {
  const _PasskeyRow({required this.passkey, this.now});

  final Passkey passkey;
  final DateTime? now;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    child: Row(
      children: [
        const Icon(Icons.key_rounded, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(PasskeysScreen.name(passkey), style: const TextStyle(fontSize: 15)),
              const SizedBox(height: 2),
              Text(
                PasskeysScreen.detail(passkey, now: now),
                style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        const Pill('Active'),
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
    child: Text(text, style: const TextStyle(fontSize: 15, color: AppColors.textSecondary)),
  );
}
