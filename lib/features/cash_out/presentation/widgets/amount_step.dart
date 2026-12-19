import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/format/money.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/amount_keypad.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/hero_amount.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../pay/domain/entities/dollar_amount.dart';
import '../../domain/entities/local_money.dart';
import '../cubit/cash_out_cubit.dart';
import 'account_chip.dart';

/// One job: how much. Typed in dollars or in the account's currency, with the other shown underneath.
class AmountStep extends StatelessWidget {
  const AmountStep({super.key, required this.state});

  final CashOutState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CashOutCubit>();
    final country = state.country;
    final available = state.availableCents;
    final dollars = state.typesDollars;
    final other = dollars
        ? LocalMoney.whole(country.symbol, (state.estimateLocal ?? 0) * 100)
        : Money.dollars(DollarAmount.decimal(state.cents));
    return Column(
      children: [
        AccountChip(payee: state.payee),
        const Spacer(),
        Text(
          dollars ? 'You send' : 'They receive',
          style: TextStyle(fontSize: 14, color: context.colors.textSecondary),
        ),
        const SizedBox(height: 10),
        HeroAmount(
          symbol: dollars ? '\$' : country.symbol,
          value: state.amount.isEmpty ? '0' : _grouped(state.amount),
          color: state.amount.isEmpty ? context.colors.textDisabled : context.colors.textPrimary,
        ),
        const SizedBox(height: 10),
        Pressable(
          onTap: state.canSwitchUnit ? cubit.switchUnit : null,
          child: Glass(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                FliqIcon('arrow.up.arrow.down', size: 16, color: context.colors.textSecondary),
                const SizedBox(width: 6),
                Text(
                  dollars ? 'They receive ' : 'You send ',
                  style: TextStyle(fontSize: 14, color: context.colors.textSecondary),
                ),
                Text(
                  other,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: context.colors.textPrimary),
                ),
              ],
            ),
          ),
        ),
        if (state.rate case final rate?)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              '\$1 = ${LocalMoney.rate(country.symbol, rate.perDollarE4)}',
              style: TextStyle(fontSize: 13, color: context.colors.textSecondary),
            ),
          ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                available == null
                    ? ' '
                    : state.isOverBalance
                    ? 'More than the ${Money.dollars(DollarAmount.decimal(available))} in your balance'
                    : 'In your balance ${Money.dollars(DollarAmount.decimal(available))}',
                style: TextStyle(
                  fontSize: 14,
                  color: state.isOverBalance ? context.colors.warning : context.colors.textTertiary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (available != null && available > 2) ...[
              const SizedBox(width: 10),
              Pressable(
                onTap: cubit.useMax,
                child: Container(
                  height: 28,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  alignment: Alignment.center,
                  decoration: ShapeDecoration(
                    shape: StadiumBorder(side: BorderSide(color: context.colors.hairline)),
                  ),
                  child: Text(
                    'Max',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: context.colors.textPrimary),
                  ),
                ),
              ),
            ],
          ],
        ),
        const Spacer(),
        AmountKeypad(
          allowsDecimal: dollars,
          onKey: (key) => cubit.type('${state.amount}$key'),
          onDelete: cubit.delete,
          onClear: cubit.clear,
        ),
        const SizedBox(height: 8),
        if (state.error case final error?)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              error,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: context.colors.warning),
            ),
          ),
        PrimaryButton(
          label: state.isQuoting ? 'Getting it ready' : 'Continue',
          isLoading: state.isQuoting,
          onPressed: state.canContinue ? cubit.quote : null,
        ),
      ],
    );
  }

  static String _grouped(String typed) {
    final parts = typed.split('.');
    final whole = int.tryParse(parts.first) ?? 0;
    final grouped = Money.amount('$whole').split('.').first;
    return parts.length > 1 ? '$grouped.${parts[1]}' : grouped;
  }
}
