import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/institution_logo.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../send/domain/entities/institution.dart';
import '../../../send/domain/entities/send_method.dart';
import '../../../send/domain/entities/verified_account.dart';
import '../cubit/account_entry_cubit.dart';

/// The iPhone's link blue, for a text button such as Change.
Color linkColor(BuildContext context) => context.colors.isDark ? const Color(0xFF8FB4FF) : const Color(0xFF2F6BE0);

/// The account number first, then the bank finds itself: the likeliest banks are asked at once and the one that knows
/// the account appears with the name on it, as OPay and Moniepoint do. Shared by Send and Add account, as the
/// iPhone's FindAccountFields.
class FindAccountFields extends StatefulWidget {
  const FindAccountFields({super.key, this.autoFocus = true});

  final bool autoFocus;

  @override
  State<FindAccountFields> createState() => _FindAccountFieldsState();
}

class _FindAccountFieldsState extends State<FindAccountFields> {
  final _number = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _number.text = context.read<AccountEntryCubit>().state.number;
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _number.dispose();
    _focus.dispose();
    super.dispose();
  }

  bool get _isBank => context.read<AccountEntryCubit>().state.method == SendMethod.bank;

  Future<void> _paste() async {
    final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    if (text == null || !mounted) return;
    final cubit = context.read<AccountEntryCubit>();
    final digits = text.replaceAll(RegExp(r'\D'), '');
    final number = digits.length > cubit.state.maxLength ? digits.substring(0, cubit.state.maxLength) : digits;
    _number.text = number;
    unawaited(cubit.numberChanged(number));
  }

  void _clear() {
    _number.clear();
    unawaited(context.read<AccountEntryCubit>().numberChanged(''));
    _focus.requestFocus();
  }

  Future<void> _chooseProvider() async {
    final cubit = context.read<AccountEntryCubit>();
    cubit.stopChecking();
    final picked = await showModalBottomSheet<Institution>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.colors.sheet,
      builder: (_) => ProviderPicker(
        providers: cubit.state.providers,
        selected: cubit.state.institution,
        title: _isBank ? 'Choose bank' : 'Choose provider',
      ),
    );
    if (!mounted) return;
    if (picked != null) cubit.chooseFromList(picked);
    if (!cubit.state.isComplete) return _focus.requestFocus();
    if (cubit.state.verified == null) await cubit.verify();
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<AccountEntryCubit, AccountEntryState>(
    listenWhen: (before, now) =>
        before.number != now.number || (before.verified == null && now.verified != null) || before.error != now.error,
    listener: (context, state) {
      if (_number.text != state.number) _number.text = state.number;
      if (state.checksOnLastDigit) _focus.unfocus();
      if (state.verified != null) unawaited(HapticFeedback.lightImpact());
      if (state.error != null) unawaited(HapticFeedback.heavyImpact());
    },
    builder: (context, state) {
      final isBank = state.method == SendMethod.bank;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _label(isBank ? 'Account number' : 'Phone number'),
          _field(state, isBank: isBank),
          if (state.isComplete) ...[_label(isBank ? 'Bank' : 'Network'), _bankSection(state, isBank: isBank)],
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: _below(state, isBank: isBank),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 18),
            child: Row(
              children: [
                FliqIcon('exclamationmark.shield.fill', size: 15, color: context.colors.textSecondary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    "Check the details. A payout to the wrong account can't be pulled back.",
                    style: TextStyle(fontSize: 13, color: context.colors.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    },
  );

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(top: 22, bottom: 8),
    child: Text(
      text,
      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: context.colors.textPrimary),
    ),
  );

  Color _stroke(AccountEntryState state) {
    if (state.verified != null) return context.colors.confirmed.withValues(alpha: 0.9);
    if (state.error != null) return context.colors.warning.withValues(alpha: 0.8);
    return _focus.hasFocus ? context.colors.wash(0.45) : Colors.transparent;
  }

  Widget _field(AccountEntryState state, {required bool isBank}) {
    final cubit = context.read<AccountEntryCubit>();
    final Widget trailing;
    if (state.number.isEmpty) {
      trailing = Pressable(
        onTap: _paste,
        child: Container(
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          decoration: ShapeDecoration(color: context.colors.wash(0.16), shape: const StadiumBorder()),
          child: Text(
            'Paste',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.colors.textPrimary),
          ),
        ),
      );
    } else if (state.verified != null) {
      trailing = FliqIcon('checkmark.circle.fill', size: 20, color: context.colors.confirmed);
    } else if (state.isVerifying) {
      trailing = SizedBox.square(
        dimension: 18,
        child: CircularProgressIndicator(strokeWidth: 2, color: context.colors.textSecondary),
      );
    } else {
      trailing = Pressable(
        onTap: _clear,
        child: FliqIcon('xmark.circle.fill', size: 18, color: context.colors.textTertiary, semanticLabel: 'Clear'),
      );
    }
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      height: 62,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: ShapeDecoration(
        color: context.colors.glassFill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: _stroke(state) == Colors.transparent ? context.colors.glassStroke : _stroke(state),
            width: _stroke(state) == Colors.transparent ? 1 : 1.5,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _number,
              focusNode: _focus,
              autofocus: widget.autoFocus,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(state.maxLength),
              ],
              onChanged: (text) => unawaited(cubit.numberChanged(text)),
              cursorColor: context.colors.textPrimary,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: context.colors.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              decoration: InputDecoration(
                hintText: isBank ? '0000000000' : '07XX XXX XXX',
                hintStyle: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: context.colors.textTertiary),
                filled: false,
                isCollapsed: true,
                contentPadding: EdgeInsets.zero,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 36),
            child: Align(widthFactor: 1, alignment: Alignment.centerRight, child: trailing),
          ),
        ],
      ),
    );
  }

  /// The bank: found on its own, or a few likely ones to tap, as OPay shows them.
  Widget _bankSection(AccountEntryState state, {required bool isBank}) {
    final cubit = context.read<AccountEntryCubit>();
    final institution = state.institution;
    if (state.verified != null && institution != null) {
      return Glass(
        radius: 18,
        height: 58,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            InstitutionLogo(name: institution.name, logoKey: institution.logoKey, size: 30),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                institution.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500, color: context.colors.textPrimary),
              ),
            ),
            Pressable(
              onTap: _chooseProvider,
              child: Text(
                'Change',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: linkColor(context)),
              ),
            ),
          ],
        ),
      );
    }
    final shown = state.asking.length > 1
        ? state.asking
        : state.guesses.where((bank) => !state.ruledOut.contains(bank)).take(3).toList();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final bank in shown)
          Pressable(
            key: ValueKey('bank-${bank.code}'),
            scale: 0.95,
            onTap: () => unawaited(cubit.pickInstitution(bank)),
            child: Glass(
              height: 40,
              padding: const EdgeInsets.only(left: 6, right: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  InstitutionLogo(name: bank.name, logoKey: bank.logoKey, size: 22),
                  const SizedBox(width: 8),
                  Text(
                    bank.name,
                    maxLines: 1,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: context.colors.textPrimary),
                  ),
                ],
              ),
            ),
          ),
        Pressable(
          scale: 0.95,
          onTap: _chooseProvider,
          child: Glass(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                FliqIcon('magnifyingglass', size: 14, color: context.colors.textPrimary),
                const SizedBox(width: 6),
                Text(
                  isBank ? 'Other bank' : 'Other network',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: context.colors.textPrimary),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _below(AccountEntryState state, {required bool isBank}) {
    if (state.verified case final verified?) return RecipientCard(account: verified, key: const ValueKey('card'));
    if (state.isVerifying) {
      final line = state.asking.length > 1
          ? 'Finding the ${isBank ? 'bank' : 'network'}'
          : 'Checking with ${(state.asking.firstOrNull ?? state.institution)?.name ?? 'the bank'}';
      return Row(
        key: const ValueKey('checking'),
        children: [
          SizedBox.square(
            dimension: 12,
            child: CircularProgressIndicator(strokeWidth: 1.5, color: context.colors.textSecondary),
          ),
          const SizedBox(width: 8),
          Text(line, style: TextStyle(fontSize: 14, color: context.colors.textSecondary)),
        ],
      );
    }
    if (state.error case final error?) {
      return Text(
        error,
        key: const ValueKey('error'),
        style: TextStyle(fontSize: 14, color: context.colors.warning),
      );
    }
    if (state.isComplete && state.ruledOut.isNotEmpty) {
      final names = state.ruledOut.map((bank) => bank.name).toList()..sort();
      return Text(
        'Not found at ${names.join(', ')}. Pick the ${isBank ? 'bank' : 'network'}.',
        key: const ValueKey('ruled-out'),
        style: TextStyle(fontSize: 14, color: context.colors.textSecondary),
      );
    }
    return const SizedBox(width: double.infinity, key: ValueKey('empty'));
  }
}

/// Who the money goes to, as the bank names them: the moment the person knows it's right.
class RecipientCard extends StatelessWidget {
  const RecipientCard({super.key, required this.account});

  final VerifiedAccount account;

  static String initials(String name) =>
      name.split(' ').where((part) => part.isNotEmpty).take(2).map((part) => part[0]).join().toUpperCase();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: ShapeDecoration(
      color: Color.alphaBlend(context.colors.confirmed.withValues(alpha: 0.12), context.colors.glassFill),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: context.colors.glassStroke),
      ),
    ),
    child: Row(
      children: [
        SizedBox.square(
          dimension: 52,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: context.colors.confirmed.withValues(alpha: 0.22),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  initials(account.accountName),
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: context.colors.textPrimary),
                ),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: context.colors.canvas, width: 2),
                  ),
                  child: InstitutionLogo(name: account.bankName, logoKey: account.logoKey, size: 20),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                account.accountName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: context.colors.textPrimary),
              ),
              const SizedBox(height: 3),
              Text(
                '${account.bankName} · ${account.number}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  color: context.colors.textSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
        FliqIcon('checkmark.circle.fill', size: 22, color: context.colors.confirmed),
      ],
    ),
  );
}

/// A searchable list of banks or mobile money providers, with their logos.
class ProviderPicker extends StatefulWidget {
  const ProviderPicker({super.key, required this.providers, required this.title, this.selected});

  final List<Institution> providers;
  final Institution? selected;
  final String title;

  @override
  State<ProviderPicker> createState() => _ProviderPickerState();
}

class _ProviderPickerState extends State<ProviderPicker> {
  var _query = '';

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final shown = query.isEmpty
        ? widget.providers
        : widget.providers.where((provider) => provider.name.toLowerCase().contains(query)).toList();
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.85,
        child: Column(
          children: [
            Text(widget.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: SearchField(prompt: 'Search', onChanged: (text) => setState(() => _query = text)),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: shown.length,
                itemBuilder: (context, index) {
                  final provider = shown[index];
                  return Pressable(
                    scale: 0.98,
                    onTap: () => Navigator.of(context).pop(provider),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      child: Row(
                        children: [
                          InstitutionLogo(name: provider.name, logoKey: provider.logoKey, size: 32),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              provider.name,
                              style: TextStyle(fontSize: 16, color: context.colors.textPrimary),
                            ),
                          ),
                          if (provider == widget.selected)
                            FliqIcon('checkmark', size: 17, color: context.colors.confirmed),
                        ],
                      ),
                    ),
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

/// A rounded search box with a clear button.
class SearchField extends StatefulWidget {
  const SearchField({super.key, required this.prompt, required this.onChanged, this.autofocus = false});

  final String prompt;
  final ValueChanged<String> onChanged;
  final bool autofocus;

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Glass(
    radius: 14,
    height: 50,
    padding: const EdgeInsets.symmetric(horizontal: 14),
    child: Row(
      children: [
        FliqIcon('magnifyingglass', size: 18, color: context.colors.textTertiary),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            controller: _text,
            autofocus: widget.autofocus,
            autocorrect: false,
            onChanged: (text) {
              setState(() {});
              widget.onChanged(text);
            },
            cursorColor: context.colors.textPrimary,
            style: TextStyle(fontSize: 16, color: context.colors.textPrimary),
            decoration: InputDecoration(
              hintText: widget.prompt,
              hintStyle: TextStyle(fontSize: 16, color: context.colors.textTertiary),
              filled: false,
              isCollapsed: true,
              contentPadding: EdgeInsets.zero,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
            ),
          ),
        ),
        if (_text.text.isNotEmpty)
          Pressable(
            onTap: () {
              _text.clear();
              setState(() {});
              widget.onChanged('');
            },
            child: FliqIcon(
              'xmark.circle.fill',
              size: 18,
              color: context.colors.textTertiary,
              semanticLabel: 'Clear search',
            ),
          ),
      ],
    ),
  );
}
