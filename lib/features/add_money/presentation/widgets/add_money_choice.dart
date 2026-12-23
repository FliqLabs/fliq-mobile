import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/fliq_user_mark.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/logo_stack.dart';
import '../../../../core/widgets/nigeria_flag.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/sheet_row.dart';
import '../../../auth/presentation/bloc/session_cubit.dart';
import '../../../send/presentation/cubit/send_cubit.dart';
import 'send_box.dart';

/// What Add money and Send open, as on the iPhone's MoneyChoiceCard: a short card of ways. `paste` is the one-box
/// Send the Home bank card opens.
enum MoneyChoice { add, send, paste }

/// Where a picked way goes: a route, with what it needs.
final class MoneyPick {
  const MoneyPick(this.route, {this.extra});

  final String route;
  final Object? extra;
}

class MoneyChoiceCard extends StatelessWidget {
  const MoneyChoiceCard({super.key, required this.choice, this.hasName});

  final MoneyChoice choice;

  /// Whether to offer "Your fliq name". Read from the session when not given.
  final bool? hasName;

  static Future<MoneyPick?> show(BuildContext context, MoneyChoice choice) => showModalBottomSheet<MoneyPick>(
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.3),
    builder: (_) => choice == MoneyChoice.paste
        ? BlocProvider(
            create: (_) => getIt<SendCubit>()..load(),
            child: MoneyChoiceCard(choice: choice),
          )
        : MoneyChoiceCard(choice: choice),
  );

  static String subtitle(MoneyChoice choice) => switch (choice) {
    MoneyChoice.add => 'It lands in your balance as dollars.',
    MoneyChoice.send => 'How do you want to send it?',
    MoneyChoice.paste => 'Paste an account number. We find the bank.',
  };

  @override
  Widget build(BuildContext context) {
    final named =
        hasName ??
        switch (context.watch<SessionCubit>().state) {
          SignedIn(:final user) => user?.hasName ?? false,
          _ => false,
        };
    void pick(MoneyPick way) => Navigator.of(context).pop(way);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Container(
          margin: const EdgeInsets.fromLTRB(8, 0, 8, 8),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          decoration: BoxDecoration(color: context.colors.sheet, borderRadius: BorderRadius.circular(36)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: Pressable(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(color: context.colors.surfaceRaised, shape: BoxShape.circle),
                    child: FliqIcon('xmark', size: 16, color: context.colors.textPrimary, semanticLabel: 'Close'),
                  ),
                ),
              ),
              Glass.circle(
                size: 64,
                child: FliqIcon(
                  choice == MoneyChoice.add ? 'plus' : 'paperplane',
                  size: 30,
                  color: context.colors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                choice == MoneyChoice.add ? 'Add money' : 'Send money',
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -0.4),
              ),
              const SizedBox(height: 6),
              Text(subtitle(choice), style: TextStyle(fontSize: 15, color: context.colors.textSecondary)),
              const SizedBox(height: 24),
              if (choice == MoneyChoice.paste)
                SendBox(onPick: pick)
              else
                Glass(
                  radius: 24,
                  child: Column(
                    children: choice == MoneyChoice.send ? _sendRows(context, pick) : _addRows(context, pick, named),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _sendRows(BuildContext context, ValueChanged<MoneyPick> pick) => [
    SheetRow(
      title: 'To a bank account',
      detail: 'Bank or mobile money, new or saved',
      mark: FliqIcon('building.columns', size: 24, color: context.colors.textPrimary),
      onTap: () => pick(const MoneyPick(Routes.newAccount)),
    ),
    const SheetDivider(),
    SheetRow(
      title: 'To a fliq user',
      detail: 'Instant, no fee',
      mark: const FliqUserMark(size: 34),
      onTap: () => pick(const MoneyPick(Routes.send)),
    ),
    const SheetDivider(),
    SheetRow(
      title: 'To a wallet',
      detail: 'Any stablecoin wallet or exchange',
      mark: FliqIcon('wallet.bifold', size: 24, color: context.colors.textPrimary),
      onTap: () => pick(const MoneyPick(Routes.walletSend)),
    ),
  ];

  List<Widget> _addRows(BuildContext context, ValueChanged<MoneyPick> pick, bool named) => [
    SheetRow(
      title: 'Bank transfer',
      detail: 'Pay in naira from any Nigerian bank',
      mark: const NigeriaFlag(),
      trailing: const LogoStack(
        size: 22,
        assets: ['assets/logos/banks/gtbank.png', 'assets/logos/banks/opay.png', 'assets/logos/banks/access-bank.png'],
      ),
      onTap: () => pick(const MoneyPick(Routes.addMoney)),
    ),
    const SheetDivider(),
    SheetRow(
      title: 'External wallet',
      detail: 'From any wallet or exchange',
      mark: FliqIcon('wallet.bifold', size: 24, color: context.colors.textPrimary),
      onTap: () => pick(const MoneyPick(Routes.receive)),
    ),
    if (named) ...[
      const SheetDivider(),
      SheetRow(
        title: 'Your fliq name',
        detail: 'Anyone on fliq can pay you',
        mark: const FliqUserMark(size: 34),
        onTap: () => pick(const MoneyPick(Routes.fliqName)),
      ),
    ],
  ];
}

/// Add money's card, kept for the screens that open it by this name. Gives back the route of the way picked.
class AddMoneyChoice extends StatelessWidget {
  const AddMoneyChoice({super.key, this.hasName});

  final bool? hasName;

  static Future<String?> show(BuildContext context) async =>
      (await MoneyChoiceCard.show(context, MoneyChoice.add))?.route;

  @override
  Widget build(BuildContext context) => MoneyChoiceCard(choice: MoneyChoice.add, hasName: hasName);
}
