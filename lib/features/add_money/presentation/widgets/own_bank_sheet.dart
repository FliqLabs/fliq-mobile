import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/format/names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/institution_logo.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../onboarding/presentation/cubit/own_account_cubit.dart';

/// "Your bank", as the iPhone's Add money opens it: refunds go back to a Nigerian bank in your own name, so the first
/// top-up asks for it. Type the number, the bank finds itself and confirms the name, save it. Nothing is paid.
class OwnBankSheet extends StatefulWidget {
  const OwnBankSheet({super.key});

  /// True once an account was saved as yours.
  static Future<bool> show(BuildContext context, {OwnAccountCubit Function()? cubit}) async =>
      await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        backgroundColor: context.colors.sheet,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
        builder: (_) =>
            BlocProvider(create: (_) => cubit?.call() ?? getIt<OwnAccountCubit>(), child: const OwnBankSheet()),
      ) ??
      false;

  @override
  State<OwnBankSheet> createState() => _OwnBankSheetState();
}

class _OwnBankSheetState extends State<OwnBankSheet> {
  final _number = TextEditingController();

  @override
  void dispose() {
    _number.dispose();
    super.dispose();
  }

  void _set(String text) {
    final digits = text.replaceAll(RegExp(r'\D'), '');
    final number = digits.length > OwnAccountState.maxLength ? digits.substring(0, OwnAccountState.maxLength) : digits;
    _number.value = TextEditingValue(
      text: number,
      selection: TextSelection.collapsed(offset: number.length),
    );
    unawaited(context.read<OwnAccountCubit>().numberChanged(number));
  }

  Future<void> _paste() async {
    final pasted = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    if (pasted != null && mounted) _set(pasted);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return BlocConsumer<OwnAccountCubit, OwnAccountState>(
      listenWhen: (before, now) => !before.isDone && now.isDone,
      listener: (context, _) => Navigator.of(context).pop(true),
      builder: (context, state) {
        final cubit = context.read<OwnAccountCubit>();
        final verified = state.verified;
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Center(
                  child: Text('Your bank', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                ),
                const SizedBox(height: 20),
                _label(context, 'Account number'),
                Glass(
                  radius: 18,
                  height: 62,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _number,
                          autofocus: true,
                          keyboardType: TextInputType.number,
                          onChanged: _set,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                            color: c.textPrimary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                          decoration: InputDecoration(
                            isCollapsed: true,
                            contentPadding: EdgeInsets.zero,
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            hintText: '0000000000',
                            hintStyle: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: c.textTertiary),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 64,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: switch (state) {
                            _ when state.number.isEmpty => Pressable(
                              onTap: () => unawaited(_paste()),
                              child: Container(
                                height: 30,
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                alignment: Alignment.center,
                                decoration: ShapeDecoration(color: c.wash(0.16), shape: const StadiumBorder()),
                                child: Text(
                                  'Paste',
                                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.textPrimary),
                                ),
                              ),
                            ),
                            _ when verified != null => FliqIcon('checkmark.circle.fill', size: 20, color: c.confirmed),
                            _ when state.search == OwnAccountSearch.searching => const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            _ => Pressable(
                              onTap: () => _set(''),
                              child: FliqIcon(
                                'xmark.circle.fill',
                                size: 18,
                                color: c.textTertiary,
                                semanticLabel: 'Clear',
                              ),
                            ),
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                if (verified != null) ...[
                  const SizedBox(height: 18),
                  _label(context, 'Bank'),
                  Row(
                    children: [
                      InstitutionLogo(name: verified.bankName, logoKey: verified.logoKey, size: 30),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          verified.bankName,
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500, color: c.textPrimary),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Glass(
                    radius: 18,
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            Names.titleCase(verified.accountName),
                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: c.textPrimary),
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else if (state.search == OwnAccountSearch.notFound) ...[
                  const SizedBox(height: 12),
                  Text(
                    "We couldn't find this account at the usual banks. Check the number.",
                    style: TextStyle(fontSize: 14, color: c.warning),
                  ),
                ],
                if (state.error case final error?) ...[
                  const SizedBox(height: 12),
                  Text(error, style: TextStyle(fontSize: 14, color: c.warning)),
                ],
                const SizedBox(height: 18),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FliqIcon('exclamationmark.shield.fill', size: 16, color: c.textSecondary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        "Check the details. A payout to the wrong account can't be pulled back.",
                        style: TextStyle(fontSize: 13, color: c.textSecondary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  label: 'Save account',
                  isLoading: state.isSaving,
                  onPressed: state.canContinue ? () => unawaited(cubit.save()) : null,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _label(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 8),
    child: Text(
      text,
      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: context.colors.textSecondary),
    ),
  );
}
