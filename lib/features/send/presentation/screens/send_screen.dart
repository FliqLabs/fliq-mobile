import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format/names.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/fliq_screen.dart';
import '../../../../core/widgets/institution_logo.dart';
import '../../../../core/widgets/list_row.dart';
import '../../../../core/widgets/logo_stack.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../pay/domain/entities/payee.dart';
import '../../domain/entities/saved_bank.dart';
import '../../domain/entities/send_target.dart';
import '../../domain/entities/verified_account.dart';
import '../cubit/send_cubit.dart';
import '../widgets/saved_strip.dart';
import '../widgets/search_bar.dart';
import '../widgets/send_lists.dart';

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

  /// A bank or mobile money account is a cash-out; a person is a dollar send.
  void _pay(Payee payee) => context.push(payee is BankPayee ? Routes.cashOut : Routes.pay, extra: payee);

  Future<void> _payNewAccount(VerifiedAccount account) async {
    final payee = await context.read<SendCubit>().payeeFor(account);
    if (payee != null && mounted) _pay(payee);
  }

  void _cashOut(SendState state) {
    if (state.ownBank case final own?) return _pay(SendPayees.bank(own));
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.colors.sheet,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Which account is yours?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(
                state.otherBanks.isEmpty
                    ? 'Paste your account number below. Then hold it and pick This is my account.'
                    : 'Hold one of your saved accounts and pick This is my account. Or paste a new one below.',
                style: TextStyle(fontSize: 15, color: context.colors.textSecondary),
              ),
              const SizedBox(height: 16),
              PrimaryButton(
                label: 'OK',
                onPressed: () {
                  Navigator.of(sheet).pop();
                  _focus.requestFocus();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _bankOptions(SavedBank bank) {
    final cubit = context.read<SendCubit>();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.colors.sheet,
      builder: (sheet) => SafeArea(
        child: ListTile(
          leading: const FliqIcon('person.fill'),
          title: const Text('This is my account'),
          subtitle: const Text('Shown first, and used for refunds'),
          onTap: () {
            Navigator.of(sheet).pop();
            unawaited(cubit.makeOwn(bank));
          },
        ),
      ),
    );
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

  List<Widget> _lists(SendState state) => [
    ListRow(
      title: 'Cash out to me',
      subtitle: state.cashOutDetail,
      leading: const RoundMark(child: FliqIcon('building.columns')),
      onTap: () => _cashOut(state),
      showsDivider: false,
    ),
    SectionHeader(
      'Bank accounts',
      trailing: GlassPill(label: 'Manage', onTap: () => context.push(Routes.settings)),
    ),
    if (state.banks.length > savedRowLimit)
      SavedStrip(
        banks: [?state.ownBank, ...state.otherBanks],
        onPick: (bank) => _pay(SendPayees.bank(bank)),
        onHold: _bankOptions,
        onNew: () => context.push(Routes.newAccount),
      )
    else ...[
      if (state.ownBank case final own?) BankRow(bank: own, onTap: () => _pay(SendPayees.bank(own))),
      for (final bank in state.otherBanks)
        BankRow(bank: bank, onTap: () => _pay(SendPayees.bank(bank)), onLongPress: () => _bankOptions(bank)),
      ListRow(
        title: 'New bank account',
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
            Flexible(child: Text('Any Nigerian bank')),
          ],
        ),
        leading: const RoundMark(child: FliqIcon('plus', size: 18)),
        onTap: () => context.push(Routes.newAccount),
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

  List<Widget> _matches(SendState state) {
    final banks = state.matchingBanks;
    final people = state.matchingPeople;
    return [
      if (banks.isNotEmpty) ...[
        const SectionHeader('Saved'),
        for (final bank in banks) BankRow(bank: bank, onTap: () => _pay(SendPayees.bank(bank))),
      ],
      if (people.isNotEmpty) ...[
        const SectionHeader('Users'),
        for (final person in people)
          PersonRow(
            person: person,
            onTap: () => context.push(Routes.person, extra: SendPayees.person(person)),
          ),
      ],
      ?_result(state, hasMatches: banks.isNotEmpty || people.isNotEmpty),
      if (state.error case final error?) NoteRow(error),
    ];
  }

  Widget? _result(SendState state, {required bool hasMatches}) => switch (state.target) {
    EmptyTarget() => null,
    PartNumberTarget(:final digits) => NoteRow('$digits of ${SendTarget.accountNumberLength} digits'),
    BankNumberTarget() => _bank(state),
    PersonTarget(:final handle) when state.isLookingForPeople => NoteRow('Looking for @$handle…', isBusy: true),
    PersonTarget(:final handle) => hasMatches ? null : NoteRow('No one on fliq is called @$handle'),
    UnknownTarget() => hasMatches ? null : const NoteRow('Type a name, a @username or a 10-digit account number.'),
  };

  Widget? _bank(SendState state) => switch (state.bankSearch) {
    BankSearch.idle || BankSearch.searching => const NoteRow('Finding the bank…', isBusy: true),
    BankSearch.notFound => const NoteRow("We couldn't find this account at the usual banks. Check the number."),
    BankSearch.found => _foundAccount(state.foundAccount!, isSaving: state.isSaving),
  };

  Widget _foundAccount(VerifiedAccount account, {required bool isSaving}) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SectionHeader('Account'),
      ListRow(
        title: Names.titleCase(account.accountName),
        subtitle: '${account.bankName} · ${account.number}',
        leading: InstitutionLogo(name: account.bankName, logoKey: account.logoKey),
        onTap: isSaving ? null : () => _payNewAccount(account),
        showsDivider: false,
      ),
      if (isSaving) LinearProgressIndicator(minHeight: 1, color: context.colors.textSecondary),
    ],
  );
}
