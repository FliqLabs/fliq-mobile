import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/format/names.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/fliq_user_mark.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/institution_logo.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/sheet_row.dart';
import '../../../pay/domain/entities/payee.dart';
import '../../../send/domain/entities/send_target.dart';
import '../../../send/domain/entities/wallet_chain.dart';
import '../../../send/presentation/cubit/send_cubit.dart';
import 'add_money_choice.dart';

/// Send's one box, as the iPhone's SendBox: paste an account number or a fliq name, and it works out which one it
/// is. An account number is matched to its bank by asking the banks, so the user never picks one first.
class SendBox extends StatefulWidget {
  const SendBox({super.key, required this.onPick});

  final ValueChanged<MoneyPick> onPick;

  @override
  State<SendBox> createState() => _SendBoxState();
}

class _SendBoxState extends State<SendBox> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _set(String value) {
    _text.text = value;
    unawaited(context.read<SendCubit>().queryChanged(value));
    setState(() {});
  }

  Future<void> _paste() async {
    final pasted = (await Clipboard.getData(Clipboard.kTextPlain))?.text?.trim();
    if (pasted != null && pasted.isNotEmpty && mounted) _set(pasted);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Glass(
          height: 58,
          padding: const EdgeInsets.only(left: 18, right: 12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('send.box'),
                  controller: _text,
                  autofocus: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  style: TextStyle(fontSize: 17, color: c.textPrimary),
                  onChanged: (value) {
                    unawaited(context.read<SendCubit>().queryChanged(value));
                    setState(() {});
                  },
                  decoration: InputDecoration(
                    isCollapsed: true,
                    contentPadding: EdgeInsets.zero,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    hintText: 'Account number, wallet or fliq name',
                    hintStyle: TextStyle(fontSize: 17, color: c.textTertiary),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              if (_text.text.isEmpty)
                Pressable(
                  onTap: () => unawaited(_paste()),
                  child: Container(
                    height: 30,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.center,
                    decoration: ShapeDecoration(color: c.inverse, shape: const StadiumBorder()),
                    child: Text(
                      'Paste',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.onInverse),
                    ),
                  ),
                )
              else
                Pressable(
                  onTap: () => _set(''),
                  child: FliqIcon('xmark.circle.fill', size: 20, color: c.textTertiary, semanticLabel: 'Clear'),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        BlocBuilder<SendCubit, SendState>(
          builder: (context, state) => AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
            child: Glass(radius: 24, child: Column(children: _result(context, state))),
          ),
        ),
      ],
    );
  }

  List<Widget> _result(BuildContext context, SendState state) => switch (SendTarget.read(_text.text)) {
    EmptyTarget() => [
      SheetRow(
        title: 'Saved and recent',
        detail: 'People and accounts you paid before',
        mark: FliqIcon('person.2', size: 22, color: context.colors.textPrimary),
        onTap: () => widget.onPick(const MoneyPick(Routes.send)),
      ),
    ],
    PartNumberTarget(:final digits) => [
      _Note(
        title: 'Bank account',
        detail: '$digits of ${SendTarget.accountNumberLength} digits',
        icon: 'building.columns',
      ),
    ],
    BankNumberTarget() => _bank(context, state),
    PersonTarget(:final handle) => [
      SheetRow(
        title: 'Pay @$handle',
        detail: 'fliq user · instant, no fee',
        mark: const FliqUserMark(size: 34),
        onTap: () => widget.onPick(MoneyPick(Routes.pay, extra: PersonPayee(handle: handle))),
      ),
    ],
    WalletTarget(:final address) => [
      SheetRow(
        title: 'Send to wallet',
        detail: SendAddress.short(address),
        mark: FliqIcon('wallet.bifold', size: 24, color: context.colors.textPrimary),
        onTap: () => widget.onPick(MoneyPick(Routes.walletSend, extra: address)),
      ),
    ],
    UnknownTarget() => [
      const _Note(
        title: "We can't read that",
        detail: 'Paste an account number, a wallet address or a fliq name.',
        icon: 'questionmark.circle',
      ),
    ],
  };

  List<Widget> _bank(BuildContext context, SendState state) => switch (state.bankSearch) {
    BankSearch.idle || BankSearch.searching => [
      Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const SizedBox.square(
              dimension: 44,
              child: Center(child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))),
            ),
            const SizedBox(width: 16),
            Text(
              'Finding the bank…',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: context.colors.textPrimary),
            ),
          ],
        ),
      ),
    ],
    BankSearch.found => [
      if (state.foundAccount case final account?)
        SheetRow(
          title: Names.titleCase(account.accountName),
          detail: '${account.bankName} · ${account.number}',
          mark: InstitutionLogo(name: account.bankName, logoKey: account.logoKey),
          onTap: () async {
            final payee = await context.read<SendCubit>().payeeFor(account);
            if (payee != null) widget.onPick(MoneyPick(Routes.cashOut, extra: payee));
          },
        ),
      const SheetDivider(),
      _ChooseBank('Not the right bank? Choose it', onTap: () => widget.onPick(const MoneyPick(Routes.newAccount))),
    ],
    BankSearch.notFound => [
      const _Note(
        title: 'No bank found yet',
        detail: "We checked the usual banks. Choose the bank and we'll confirm the name.",
        icon: 'building.columns',
      ),
      const SheetDivider(),
      _ChooseBank('Choose the bank', onTap: () => widget.onPick(const MoneyPick(Routes.newAccount))),
    ],
  };
}

class _ChooseBank extends StatelessWidget {
  const _ChooseBank(this.title, {required this.onTap});

  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    scale: 0.98,
    onTap: onTap,
    child: SizedBox(
      height: 48,
      width: double.infinity,
      child: Center(
        child: Text(
          title,
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: context.colors.textSecondary),
        ),
      ),
    ),
  );
}

class _Note extends StatelessWidget {
  const _Note({required this.title, required this.detail, required this.icon});

  final String title;
  final String detail;
  final String icon;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Row(
      children: [
        SizedBox.square(
          dimension: 44,
          child: Center(child: FliqIcon(icon, size: 22, color: context.colors.textSecondary)),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: context.colors.textPrimary),
              ),
              const SizedBox(height: 3),
              Text(detail, style: TextStyle(fontSize: 14, color: context.colors.textSecondary)),
            ],
          ),
        ),
      ],
    ),
  );
}
