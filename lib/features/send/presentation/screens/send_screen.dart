import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/format/names.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/fliq_screen.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/institution_logo.dart';
import '../../../../core/widgets/list_row.dart';
import '../../../../core/widgets/logo_stack.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/sheet_row.dart';
import '../../../pay/domain/entities/payee.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../../../settings/presentation/screens/accounts_screen.dart';
import '../../domain/entities/saved_wallet.dart';
import '../../domain/entities/send_target.dart';
import '../../domain/entities/verified_account.dart';
import '../../domain/entities/wallet_chain.dart';
import '../cubit/send_cubit.dart';
import '../widgets/saved_strip.dart';
import '../widgets/search_bar.dart';
import '../widgets/send_lists.dart';
import 'new_recipient_screens.dart';
import 'wallet_send_screen.dart';

/// Send, as its own screen: your bank account and the ones you saved, the wallets you named, a fliq username, and a
/// box at the bottom that reads anything pasted into it, as the iPhone's SendView.
class SendScreen extends StatefulWidget {
  const SendScreen({super.key});

  @override
  State<SendScreen> createState() => _SendScreenState();
}

class _SendScreenState extends State<SendScreen> {
  final _search = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _search.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _payBank(BankPayee payee) => unawaited(context.push(Routes.cashOut, extra: payee));

  void _payPerson(PersonPayee payee) => unawaited(context.push(Routes.person, extra: payee));

  Future<void> _payNewAccount(VerifiedAccount account) async {
    final payee = await context.read<SendCubit>().payeeFor(account);
    if (payee != null && mounted) _payBank(payee);
  }

  /// A new bank or mobile money account: the currency, then the account, then the amount.
  Future<void> _toBank() async {
    final cubit = context.read<SendCubit>();
    final payee = await NewRecipient.start(context);
    if (payee == null || !mounted) return;
    unawaited(cubit.load());
    _payBank(payee);
  }

  Future<void> _toWallet({String address = '', SavedWallet? wallet}) async {
    final cubit = context.read<SendCubit>();
    await WalletSendScreen.open(context, address: address, wallet: wallet, saved: cubit.state.wallets);
    if (mounted) unawaited(cubit.load());
  }

  Future<void> _manage() async {
    final cubit = context.read<SendCubit>();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider(create: (_) => getIt<SettingsCubit>()..load(), child: const AccountsScreen()),
      ),
    );
    if (mounted) unawaited(cubit.load());
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SendCubit>();
    return FliqScreen(
      title: 'Send',
      body: BlocBuilder<SendCubit, SendState>(
        builder: (context, state) => ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: state.query.trim().isEmpty ? _lists(state) : _matches(state),
        ),
      ),
      bottom: SendSearchBar(controller: _search, focusNode: _focus, onChanged: cubit.queryChanged),
    );
  }

  List<Widget> _lists(SendState state) {
    final banks = [?state.ownBank, ...state.otherBanks];
    return [
      SectionHeader(
        'Bank accounts',
        trailing: GlassPill(label: 'Manage', onTap: _manage),
      ),
      if (banks.length > savedRowLimit)
        SavedStrip(banks: banks, onPick: (bank) => _payBank(SendPayees.bank(bank)), onNew: _toBank)
      else ...[
        for (final bank in banks) BankRow(bank: bank, onTap: () => _payBank(SendPayees.bank(bank))),
        ListRow(
          title: 'Send to a new bank account',
          detail: const Row(
            children: [
              LogoStack(
                assets: [
                  'assets/logos/banks/opay.png',
                  'assets/logos/banks/gtbank.png',
                  'assets/logos/banks/access-bank.png',
                ],
              ),
              SizedBox(width: 8),
              Flexible(child: Text('Nigeria, Kenya, Uganda, Tanzania, Rwanda')),
            ],
          ),
          leading: const RoundMark(child: FliqIcon('plus', size: 16)),
          onTap: _toBank,
          showsDivider: false,
        ),
      ],
      const SectionHeader('Wallet addresses'),
      if (state.wallets.length > savedRowLimit)
        ChipStrip(
          onNew: _toWallet,
          chips: [
            for (final wallet in state.wallets)
              SavedChip(
                label: wallet.label,
                mark: WalletMark(chain: wallet.network, size: 56),
                onTap: () => _toWallet(wallet: wallet),
              ),
          ],
        )
      else ...[
        for (final wallet in state.wallets)
          WalletRow(
            wallet: wallet,
            onTap: () => _toWallet(wallet: wallet),
          ),
        ListRow(
          title: 'New wallet',
          detail: Row(
            children: [
              LogoStack(assets: [for (final chain in WalletChain.values) chain.logo]),
              const SizedBox(width: 8),
              Flexible(child: Text('${WalletChain.values.length} networks')),
            ],
          ),
          leading: const RoundMark(child: FliqIcon('plus', size: 16)),
          onTap: _toWallet,
          showsDivider: false,
        ),
      ],
      const SectionHeader('New'),
      ListRow(
        title: 'Username',
        subtitle: 'Instantly on fliq, no fee',
        leading: RoundMark(
          child: Text(
            '@',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: context.colors.textPrimary),
          ),
        ),
        onTap: _focus.requestFocus,
        showsDivider: false,
      ),
    ];
  }

  /// Saved accounts and wallets whose name, number or address holds what was typed, above what the text itself reads
  /// as.
  List<Widget> _matches(SendState state) {
    final banks = state.matchingBanks;
    final wallets = state.matchingWallets;
    final people = state.matchingPeople;
    final target = state.target;
    final hasSaved = banks.isNotEmpty || wallets.isNotEmpty;
    return [
      if (hasSaved) ...[
        const SectionHeader('Saved'),
        for (final bank in banks) BankRow(bank: bank, onTap: () => _payBank(SendPayees.bank(bank))),
        for (final wallet in wallets)
          WalletRow(
            wallet: wallet,
            onTap: () => _toWallet(wallet: wallet),
          ),
      ],
      if (people.isNotEmpty) ...[
        const SectionHeader('Users'),
        for (final person in people) PersonRow(person: person, onTap: () => _payPerson(SendPayees.person(person))),
      ],
      if (target case PersonTarget(:final handle))
        if (people.isEmpty) _userNote(handle, isLooking: state.isLookingForPeople) else const SizedBox.shrink()
      else if (target is! UnknownTarget || !hasSaved)
        Padding(padding: const EdgeInsets.only(top: 20), child: _match(state)),
      if (state.error case final error?) NoteRow(error),
    ];
  }

  Widget _userNote(String handle, {required bool isLooking}) => Padding(
    padding: const EdgeInsets.only(top: 20),
    child: Row(
      children: [
        if (isLooking) ...[
          SizedBox.square(
            dimension: 40,
            child: Center(
              child: SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: context.colors.textSecondary),
              ),
            ),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Text(
            isLooking ? 'Looking for @$handle…' : 'No one on fliq is called @$handle',
            style: TextStyle(fontSize: 15, color: context.colors.textSecondary),
          ),
        ),
      ],
    ),
  );

  /// What a typed or pasted send target turned out to be, as one card of rows to tap.
  Widget _match(SendState state) => Glass(
    radius: 24,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: switch (state.target) {
        EmptyTarget() => const [],
        PartNumberTarget(:final digits) => [
          _Note(
            title: 'Bank account',
            detail: '$digits of ${SendTarget.accountNumberLength} digits',
            icon: 'building.columns',
          ),
        ],
        BankNumberTarget() => _bank(state),
        PersonTarget(:final handle) => [
          SheetRow(
            title: 'Pay @$handle',
            detail: 'fliq user · instant, no fee',
            mark: FliqIcon('person.fill', size: 24, color: context.colors.textPrimary),
            onTap: () => _payPerson(PersonPayee(handle: handle)),
          ),
        ],
        WalletTarget(:final address) => [
          SheetRow(
            title: 'Send to wallet',
            detail: SendAddress.short(address),
            mark: FliqIcon('wallet.bifold', size: 24, color: context.colors.textPrimary),
            onTap: () => _toWallet(address: address),
          ),
        ],
        UnknownTarget() => const [
          _Note(
            title: "We can't read that",
            detail: 'Paste an account number, a wallet address or a fliq name.',
            icon: 'questionmark.circle',
          ),
        ],
      },
    ),
  );

  List<Widget> _bank(SendState state) => switch (state.bankSearch) {
    BankSearch.idle || BankSearch.searching => [
      Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            SizedBox.square(
              dimension: 44,
              child: Center(
                child: SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: context.colors.textSecondary),
                ),
              ),
            ),
            const SizedBox(width: 16),
            const Text('Finding the bank…', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    ],
    BankSearch.found => [
      SheetRow(
        title: Names.titleCase(state.foundAccount!.accountName),
        detail: '${state.foundAccount!.bankName} · ${state.foundAccount!.number}',
        mark: InstitutionLogo(name: state.foundAccount!.bankName, logoKey: state.foundAccount!.logoKey),
        onTap: state.isSaving ? () {} : () => _payNewAccount(state.foundAccount!),
      ),
      const SheetDivider(),
      _ChooseBank('Not the right bank? Choose it', onTap: _toBank),
    ],
    BankSearch.notFound => [
      const _Note(
        title: 'No bank found yet',
        detail: "We checked the usual banks. Choose the bank and we'll confirm the name.",
        icon: 'building.columns',
      ),
      const SheetDivider(),
      _ChooseBank('Choose the bank', onTap: _toBank),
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
