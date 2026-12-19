import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/fliq_screen.dart';
import '../../../../core/widgets/institution_logo.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../send/domain/entities/institution.dart';
import '../../domain/entities/payout_country.dart';
import '../cubit/new_account_cubit.dart';
import '../widgets/country_flag.dart';

/// A new bank or mobile money account: country, bank, number, and the name the bank confirms.
class NewAccountScreen extends StatefulWidget {
  const NewAccountScreen({super.key});

  @override
  State<NewAccountScreen> createState() => _NewAccountScreenState();
}

class _NewAccountScreenState extends State<NewAccountScreen> {
  final _number = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _number.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _pickBank(NewAccountState state) async {
    final cubit = context.read<NewAccountCubit>();
    final picked = await showModalBottomSheet<Institution>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.colors.sheet,
      builder: (_) => BankSearchSheet(institutions: state.institutions, selected: state.institution),
    );
    if (picked == null || !mounted) return;
    _focus.requestFocus();
    await cubit.pickInstitution(picked);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<NewAccountCubit>();
    return BlocConsumer<NewAccountCubit, NewAccountState>(
      listenWhen: (before, now) => before.saved == null && now.saved != null,
      listener: (context, state) => context.pushReplacement(Routes.cashOut, extra: state.saved),
      buildWhen: (before, now) => before != now,
      builder: (context, state) {
        if (state.number.isEmpty && _number.text.isNotEmpty) _number.clear();
        final institution = state.institution;
        return FliqScreen(
          title: 'New account',
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
            children: [
              CountryChips(selected: state.country, onSelect: (country) => unawaited(cubit.chooseCountry(country))),
              const SizedBox(height: 28),
              Pressable(
                scale: 0.98,
                onTap: state.institutions.isEmpty ? null : () => _pickBank(state),
                child: Container(
                  height: 64,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(color: context.colors.field, borderRadius: BorderRadius.circular(14)),
                  child: Row(
                    children: [
                      if (institution != null) ...[
                        InstitutionLogo(name: institution.name, logoKey: institution.logoKey, size: 30),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Text(
                          institution?.name ?? (state.isLoadingBanks ? 'Loading banks' : 'Pick a bank'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 17, color: context.colors.textPrimary),
                        ),
                      ),
                      FliqIcon('chevron.down', color: context.colors.textTertiary),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                height: 64,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: context.colors.field,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: state.verified == null ? Colors.transparent : context.colors.confirmed),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _number,
                        focusNode: _focus,
                        autofocus: true,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(state.country.maxDigits),
                        ],
                        onChanged: (text) => unawaited(cubit.numberChanged(text)),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 2.5,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                        decoration: InputDecoration(
                          hintText: (institution?.isMobileMoney ?? false) ? 'Phone number' : 'Account number',
                          hintStyle: TextStyle(letterSpacing: 0, color: context.colors.textTertiary),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                    Text(
                      '${state.number.length}/${state.country.maxDigits}',
                      style: TextStyle(fontSize: 13, color: context.colors.textTertiary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: _Confirmation(state: state),
              ),
            ],
          ),
          bottom: PrimaryButton(
            label: 'Continue',
            isLoading: state.isSaving,
            onPressed: state.canContinue ? cubit.save : null,
          ),
        );
      },
    );
  }
}

class _Confirmation extends StatelessWidget {
  const _Confirmation({required this.state});

  final NewAccountState state;

  @override
  Widget build(BuildContext context) {
    final verified = state.verified;
    if (verified != null) {
      return Row(
        children: [
          FliqIcon('checkmark.circle', size: 18, color: context.colors.confirmed),
          const SizedBox(width: 6),
          Flexible(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: verified.accountName,
                    style: TextStyle(fontWeight: FontWeight.w600, color: context.colors.confirmed),
                  ),
                  TextSpan(
                    text: ' · confirmed by ${verified.bankName}',
                    style: TextStyle(color: context.colors.textTertiary),
                  ),
                ],
              ),
              style: const TextStyle(fontSize: 13),
            ),
          ),
        ],
      );
    }
    if (state.isVerifying) {
      return Row(
        children: [
          SizedBox.square(
            dimension: 12,
            child: CircularProgressIndicator(strokeWidth: 1.5, color: context.colors.textSecondary),
          ),
          const SizedBox(width: 8),
          Text(
            'Checking with ${state.institution?.name ?? 'the bank'}',
            style: TextStyle(fontSize: 13, color: context.colors.textSecondary),
          ),
        ],
      );
    }
    if (state.error case final error?) {
      return Text(error, style: TextStyle(fontSize: 13, color: context.colors.warning));
    }
    return const SizedBox(height: 18);
  }
}

/// A chip per country fliq cashes out to, scrolling sideways so every name shows in full.
class CountryChips extends StatelessWidget {
  const CountryChips({super.key, required this.selected, required this.onSelect});

  final PayoutCountry selected;
  final ValueChanged<PayoutCountry> onSelect;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 42,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: PayoutCountry.values.length,
      separatorBuilder: (_, _) => const SizedBox(width: 8),
      itemBuilder: (context, index) {
        final country = PayoutCountry.values[index];
        final isSelected = country == selected;
        return Pressable(
          scale: 0.95,
          onTap: () => onSelect(country),
          child: Container(
            padding: const EdgeInsets.only(left: 10, right: 16),
            alignment: Alignment.center,
            decoration: ShapeDecoration(
              color: isSelected ? context.colors.inverse : context.colors.glassFill,
              shape: StadiumBorder(side: BorderSide(color: context.colors.glassStroke)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CountryFlag(country: country, size: 22),
                const SizedBox(width: 8),
                Text(
                  country.name,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: isSelected ? context.colors.onInverse : context.colors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

/// Every bank and wallet for the country, searchable by name.
class BankSearchSheet extends StatefulWidget {
  const BankSearchSheet({super.key, required this.institutions, this.selected});

  final List<Institution> institutions;
  final Institution? selected;

  static List<Institution> matches(List<Institution> institutions, String query) {
    final words = query.toLowerCase().split(' ').where((word) => word.isNotEmpty).toList();
    if (words.isEmpty) return institutions;
    return institutions.where((institution) {
      final name = institution.name.toLowerCase();
      return words.every(name.contains) || institution.code.toLowerCase() == query.toLowerCase();
    }).toList();
  }

  @override
  State<BankSearchSheet> createState() => _BankSearchSheetState();
}

class _BankSearchSheetState extends State<BankSearchSheet> {
  var _query = '';

  @override
  Widget build(BuildContext context) {
    final shown = BankSearchSheet.matches(widget.institutions, _query);
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.85,
        child: Column(
          children: [
            const SizedBox(height: 16),
            const Text('Your bank', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                autofocus: true,
                onChanged: (text) => setState(() => _query = text.trim()),
                decoration: InputDecoration(
                  hintText: 'Search banks',
                  prefixIcon: FliqIcon('magnifyingglass', color: context.colors.textTertiary),
                ),
              ),
            ),
            Expanded(
              child: shown.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'No bank called "$_query". Check the spelling.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 15, color: context.colors.textSecondary),
                      ),
                    )
                  : ListView.builder(
                      itemCount: shown.length,
                      itemBuilder: (context, index) {
                        final institution = shown[index];
                        return ListTile(
                          leading: InstitutionLogo(name: institution.name, logoKey: institution.logoKey, size: 30),
                          title: Text(institution.name),
                          trailing: institution == widget.selected
                              ? FliqIcon('checkmark', size: 18, color: context.colors.confirmed)
                              : null,
                          onTap: () => Navigator.of(context).pop(institution),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
