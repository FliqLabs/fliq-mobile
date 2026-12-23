import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/fliq_screen.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/grouped.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/sheet_row.dart';
import '../../../send/domain/entities/saved_bank.dart';
import '../cubit/settings_cubit.dart';
import '../widgets/account_card.dart';
import 'add_account_screen.dart';

/// Your own bank account and the ones you saved, as the iPhone's AccountsView. Press and hold a saved one to make it
/// yours or remove it.
class AccountsScreen extends StatelessWidget {
  const AccountsScreen({super.key});

  static Future<void> open(BuildContext context) {
    final cubit = context.read<SettingsCubit>();
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(value: cubit, child: const AccountsScreen()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, state) => FliqScreen(
        title: 'Your accounts',
        body: Stack(
          children: [
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
              children: [
                const SectionLabel('Yours'),
                if (state.ownBank case final own?)
                  AccountCard(bank: own, badge: 'Default')
                else
                  _Note(
                    state.otherBanks.isEmpty
                        ? 'Add your own account so cashing out is one tap.'
                        : 'Add your own account, or press and hold a saved one and pick This is my account.',
                  ),
                const SectionLabel('Saved'),
                if (state.otherBanks.isEmpty)
                  const _Note('Accounts you pay with "Save this account" on show up here.')
                else
                  for (final bank in state.otherBanks) AccountCard(bank: bank, onHold: () => _options(context, bank)),
                if (state.error case final error?)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(error, style: TextStyle(fontSize: 14, color: context.colors.warning)),
                  ),
              ],
            ),
            Positioned(
              right: 16,
              bottom: 12,
              child: Pressable(
                onTap: () => unawaited(_add(context)),
                child: Container(
                  height: 50,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  decoration: ShapeDecoration(
                    color: context.colors.inverse,
                    shape: const StadiumBorder(),
                    shadows: [BoxShadow(color: context.colors.shadow, blurRadius: 30, offset: const Offset(0, 10))],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FliqIcon('plus', size: 18, color: context.colors.onInverse),
                      const SizedBox(width: 6),
                      Text(
                        'Add account',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: context.colors.onInverse),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Saving an account is not a payment: confirm it with the bank, keep it, and come back to the list.
  Future<void> _add(BuildContext context) async {
    final cubit = context.read<SettingsCubit>();
    final saved = await AddAccountScreen.open(context);
    if (saved != null) await cubit.added(saved);
  }

  void _options(BuildContext context, SavedBank bank) {
    final cubit = context.read<SettingsCubit>();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.colors.sheet,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Glass(
            radius: 24,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SheetRow(
                  title: 'This is my account',
                  detail: 'Shown first, and used for refunds',
                  mark: FliqIcon('person.crop.circle', size: 24, color: context.colors.textPrimary),
                  onTap: () {
                    Navigator.of(sheet).pop();
                    unawaited(cubit.makeOwn(bank));
                  },
                ),
                const SheetDivider(),
                SheetRow(
                  title: 'Remove',
                  detail: 'You can add it again any time',
                  mark: FliqIcon('trash', size: 24, color: context.colors.danger),
                  onTap: () {
                    Navigator.of(sheet).pop();
                    unawaited(cubit.remove(bank));
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    margin: const EdgeInsets.only(bottom: 8),
    decoration: BoxDecoration(color: context.colors.surface, borderRadius: BorderRadius.circular(14)),
    child: Text(text, style: TextStyle(fontSize: 14, color: context.colors.textSecondary)),
  );
}
