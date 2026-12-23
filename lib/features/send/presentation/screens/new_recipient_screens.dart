import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/fliq_screen.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/nigeria_flag.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../cash_out/domain/entities/payout_country.dart';
import '../../../cash_out/domain/repositories/payout_accounts_repository.dart';
import '../../../cash_out/presentation/cubit/account_entry_cubit.dart';
import '../../../cash_out/presentation/widgets/country_flag.dart';
import '../../../cash_out/presentation/widgets/find_account_fields.dart';
import '../../../pay/domain/entities/payee.dart';
import '../../domain/entities/send_method.dart';

/// A currency a recipient can be paid in. The live ones carry a country; the rest show as soon.
final class PayoutCurrency {
  const PayoutCurrency(this.code, this.name, this.symbol, this.flag, {this.country});

  final String code;
  final String name;
  final String symbol;
  final String flag;
  final PayoutCountry? country;

  bool get isLive => country != null;

  static const live = [
    PayoutCurrency('NGN', 'Naira', '₦', '🇳🇬', country: PayoutCountry.ng),
    PayoutCurrency('KES', 'Kenyan Shilling', 'KSh', '🇰🇪', country: PayoutCountry.ke),
    PayoutCurrency('UGX', 'Ugandan Shilling', 'USh', '🇺🇬', country: PayoutCountry.ug),
    PayoutCurrency('TZS', 'Tanzanian Shilling', 'TSh', '🇹🇿', country: PayoutCountry.tz),
    PayoutCurrency('RWF', 'Rwandan Franc', 'FRw', '🇷🇼', country: PayoutCountry.rw),
  ];

  static const soon = [
    PayoutCurrency('BRL', 'Brazilian Real', r'R$', '🇧🇷'),
    PayoutCurrency('GBP', 'British Pound', '£', '🇬🇧'),
    PayoutCurrency('XOF', 'CFA Franc BCEAO', 'CFA', '🇸🇳'),
    PayoutCurrency('XAF', 'CFA Franc BEAC', 'FCFA', '🇨🇲'),
    PayoutCurrency('EGP', 'Egyptian Pound', 'E£', '🇪🇬'),
    PayoutCurrency('EUR', 'Euro', '€', '🇪🇺'),
    PayoutCurrency('GHS', 'Ghanaian Cedi', 'GH₵', '🇬🇭'),
    PayoutCurrency('INR', 'Indian Rupee', '₹', '🇮🇳'),
    PayoutCurrency('IDR', 'Indonesian Rupiah', 'Rp', '🇮🇩'),
    PayoutCurrency('MXN', 'Mexican Peso', r'MX$', '🇲🇽'),
    PayoutCurrency('PHP', 'Philippine Peso', '₱', '🇵🇭'),
    PayoutCurrency('ZAR', 'South African Rand', 'R', '🇿🇦'),
    PayoutCurrency('USD', 'US Dollar, to a US bank', r'$', '🇺🇸'),
    PayoutCurrency('ZMW', 'Zambian Kwacha', 'ZK', '🇿🇲'),
  ];

  bool matches(String query) {
    final typed = query.trim().toLowerCase();
    if (typed.isEmpty) return true;
    return [name, code, country?.name ?? ''].any((text) => text.toLowerCase().contains(typed));
  }
}

/// Sending to a new bank or mobile money account, as the iPhone's new-recipient steps: the currency, bank or mobile
/// money where a country has both, then the account itself. Pops with the saved account, ready for the amount.
abstract final class NewRecipient {
  static Future<BankPayee?> start(BuildContext context) =>
      Navigator.of(context).push<BankPayee>(MaterialPageRoute(builder: (_) => const RecipientCurrencyScreen()));

  /// Straight to the account, as Scan to pay's "type it instead" does.
  static Future<BankPayee?> account(BuildContext context, PayoutCountry country, SendMethod method) =>
      Navigator.of(context).push<BankPayee>(
        MaterialPageRoute(
          builder: (_) => RecipientFormScreen.withEntry(country: country, method: method),
        ),
      );

  static Future<void> _pick(BuildContext context, PayoutCountry country) async {
    final navigator = Navigator.of(context);
    final methods = SendMethod.methodsFor(country);
    final picked = methods.length == 1
        ? await account(context, country, methods.first)
        : await navigator.push<BankPayee>(MaterialPageRoute(builder: (_) => SendMethodScreen(country: country)));
    if (picked != null && navigator.mounted) navigator.pop(picked);
  }
}

/// "What currency should they receive?": the corridors that work now on top, everything else marked soon.
class RecipientCurrencyScreen extends StatefulWidget {
  const RecipientCurrencyScreen({super.key});

  @override
  State<RecipientCurrencyScreen> createState() => _RecipientCurrencyScreenState();
}

class _RecipientCurrencyScreenState extends State<RecipientCurrencyScreen> {
  var _search = '';

  @override
  Widget build(BuildContext context) {
    final live = PayoutCurrency.live.where((currency) => currency.matches(_search)).toList();
    final soon = PayoutCurrency.soon.where((currency) => currency.matches(_search)).toList();
    final letters = soon.map((currency) => currency.name[0]).toSet().toList()..sort();
    return FliqScreen(
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          const _Title('What currency should they receive?'),
          const SizedBox(height: 18),
          SearchField(prompt: 'Search currency or country', onChanged: (text) => setState(() => _search = text)),
          _section('Available now', live),
          for (final letter in letters) _section(letter, soon.where((currency) => currency.name.startsWith(letter))),
          if (live.isEmpty && letters.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 40),
              child: Text(
                'No currency matches “${_search.trim()}”',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, color: context.colors.textSecondary),
              ),
            ),
        ],
      ),
    );
  }

  Widget _section(String title, Iterable<PayoutCurrency> items) {
    final list = items.toList();
    if (list.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 26, bottom: 8),
          child: Text(
            title,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: context.colors.textSecondary),
          ),
        ),
        Glass(
          radius: 20,
          child: Column(
            children: [
              for (final (index, currency) in list.indexed)
                _CurrencyRow(
                  currency: currency,
                  isLast: index == list.length - 1,
                  onTap: currency.country == null
                      ? null
                      : () => unawaited(NewRecipient._pick(context, currency.country!)),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CurrencyRow extends StatelessWidget {
  const _CurrencyRow({required this.currency, required this.isLast, required this.onTap});

  final PayoutCurrency currency;
  final bool isLast;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final dim = currency.isLive ? 1.0 : 0.55;
    return Pressable(
      key: ValueKey(currency.code),
      scale: 0.97,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        foregroundDecoration: isLast
            ? null
            : BoxDecoration(
                border: Border(bottom: BorderSide(color: context.colors.wash(0.06))),
              ),
        child: Row(
          children: [
            Opacity(
              opacity: dim,
              child: _Flag(currency: currency),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Opacity(
                opacity: dim,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      currency.name,
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: context.colors.textPrimary),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${currency.code} (${currency.symbol})',
                      style: TextStyle(fontSize: 14, color: context.colors.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
            if (currency.isLive)
              FliqIcon('chevron.right', size: 17, color: context.colors.textTertiary)
            else
              Container(
                height: 24,
                padding: const EdgeInsets.symmetric(horizontal: 9),
                alignment: Alignment.center,
                decoration: ShapeDecoration(color: context.colors.wash(0.08), shape: const StadiumBorder()),
                child: Text(
                  'Soon',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: context.colors.textSecondary),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Flag extends StatelessWidget {
  const _Flag({required this.currency});

  final PayoutCurrency currency;

  @override
  Widget build(BuildContext context) => currency.country == PayoutCountry.ng
      ? const NigeriaFlag(size: 40)
      : ClipOval(
          child: SizedBox.square(
            dimension: 40,
            child: FittedBox(
              fit: BoxFit.cover,
              child: Text(currency.flag, style: const TextStyle(fontSize: 54)),
            ),
          ),
        );
}

/// "Bank or mobile money?"
class SendMethodScreen extends StatelessWidget {
  const SendMethodScreen({super.key, required this.country});

  final PayoutCountry country;

  @override
  Widget build(BuildContext context) {
    Future<void> pick(SendMethod method) async {
      final navigator = Navigator.of(context);
      final picked = await NewRecipient.account(context, country, method);
      if (picked != null && navigator.mounted) navigator.pop(picked);
    }

    return FliqScreen(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        children: [
          const _Title('Bank or mobile money?'),
          const SizedBox(height: 26),
          _MethodOption(
            icon: 'building.columns.fill',
            title: 'Bank account',
            detail: 'Any bank in ${country.name}',
            onTap: () => unawaited(pick(SendMethod.bank)),
          ),
          const SizedBox(height: 6),
          if (SendMethod.methodsFor(country).contains(SendMethod.mobileMoney))
            _MethodOption(
              icon: 'iphone',
              title: 'Mobile money',
              detail: 'M-Pesa or Airtel Money, lands in seconds',
              onTap: () => unawaited(pick(SendMethod.mobileMoney)),
            ),
        ],
      ),
    );
  }
}

class _MethodOption extends StatelessWidget {
  const _MethodOption({required this.icon, required this.title, required this.detail, required this.onTap});

  final String icon;
  final String title;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    key: ValueKey(title),
    scale: 0.98,
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: linkColor(context).withValues(alpha: 0.14), shape: BoxShape.circle),
            child: FliqIcon(icon, size: 23, color: linkColor(context)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: context.colors.textPrimary),
                  ),
                  const SizedBox(height: 4),
                  Text(detail, style: TextStyle(fontSize: 15, color: context.colors.textSecondary)),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: FliqIcon('chevron.right', size: 17, color: context.colors.textTertiary),
          ),
        ],
      ),
    ),
  );
}

/// "Who are you sending to?": a bank or mobile money account, confirmed by the provider before Continue.
class RecipientFormScreen extends StatefulWidget {
  const RecipientFormScreen({super.key, required this.country, required this.method});

  /// With its own account entry, for the country and method picked.
  static Widget withEntry({required PayoutCountry country, required SendMethod method}) => BlocProvider(
    create: (_) => AccountEntryCubit(getIt<PayoutAccountsRepository>(), country: country, method: method)..load(),
    child: RecipientFormScreen(country: country, method: method),
  );

  final PayoutCountry country;
  final SendMethod method;

  @override
  State<RecipientFormScreen> createState() => _RecipientFormScreenState();
}

class _RecipientFormScreenState extends State<RecipientFormScreen> {
  var _save = false;

  Future<void> _continue() async {
    final navigator = Navigator.of(context);
    final saved = await context.read<AccountEntryCubit>().save();
    if (saved == null || !navigator.mounted) return;
    navigator.pop(
      BankPayee(
        recipientId: saved.recipientId,
        accountName: saved.accountName,
        bankName: saved.bankName,
        last4: saved.last4,
        logoKey: saved.logoKey,
        country: saved.country,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isBank = widget.method == SendMethod.bank;
    return BlocBuilder<AccountEntryCubit, AccountEntryState>(
      builder: (context, state) => FliqScreen(
        body: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: _hero(isBank: isBank),
            ),
            const SizedBox(height: 18),
            const _Title('Who are you sending to?'),
            const SizedBox(height: 6),
            Text(
              'We check the account with the ${isBank ? 'bank' : 'provider'} before you pay.',
              style: TextStyle(fontSize: 15, color: context.colors.textSecondary),
            ),
            const FindAccountFields(),
          ],
        ),
        bottom: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Save this recipient',
                      style: TextStyle(fontSize: 16, color: context.colors.textPrimary),
                    ),
                  ),
                  Switch.adaptive(
                    value: _save,
                    activeTrackColor: context.colors.confirmed,
                    onChanged: (value) => setState(() => _save = value),
                  ),
                ],
              ),
            ),
            PrimaryButton(
              label: 'Continue',
              isLoading: state.isSaving,
              onPressed: state.verified == null ? null : _continue,
            ),
          ],
        ),
      ),
    );
  }

  /// The country it lands in, as a glass pill.
  Widget _hero({required bool isBank}) => Glass(
    padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CountryFlag(country: widget.country, size: 30),
        const SizedBox(width: 10),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.country.name,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: context.colors.textPrimary),
            ),
            const SizedBox(height: 1),
            Text(
              '${widget.country.currency} · ${isBank ? 'Bank account' : 'Mobile money'}',
              style: TextStyle(fontSize: 13, color: context.colors.textSecondary),
            ),
          ],
        ),
      ],
    ),
  );
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -0.5, color: context.colors.textPrimary),
  );
}
