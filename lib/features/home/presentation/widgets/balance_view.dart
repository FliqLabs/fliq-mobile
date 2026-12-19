import 'package:flutter/material.dart';

import '../../../../core/format/money.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_type.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/pressable.dart';
import '../cubit/home_cubit.dart';

class BalanceView extends StatelessWidget {
  const BalanceView({super.key, required this.state, required this.onToggleHidden});

  static const hidden = '••••';

  final HomeState state;
  final VoidCallback onToggleHidden;

  @override
  Widget build(BuildContext context) {
    final balance = state.balance;
    final rate = balance?.nairaPerDollar;
    final amount = balance == null ? '0.00' : Money.dollars(balance.usd).substring(1);
    return Column(
      children: [
        Pressable(
          onTap: onToggleHidden,
          child: Container(
            constraints: const BoxConstraints(minHeight: 36),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Balance', style: TextStyle(fontSize: 14, color: context.colors.textSecondary)),
                const SizedBox(width: 8),
                Icon(
                  state.hidesBalance ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  size: 16,
                  color: context.colors.textSecondary,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '\$',
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.w300, color: context.colors.textSecondary),
              ),
              const SizedBox(width: 2),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    state.hidesBalance ? hidden : amount,
                    maxLines: 1,
                    style: AppType.hero(context).copyWith(
                      letterSpacing: -0.8,
                      color: balance == null ? context.colors.textDisabled : context.colors.textPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (rate == null)
          Container(
            width: 200,
            height: 36,
            decoration: ShapeDecoration(color: context.colors.surface, shape: const StadiumBorder()),
          )
        else
          Glass(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text.rich(
              TextSpan(
                style: TextStyle(fontSize: 13, color: context.colors.textSecondary),
                children: [
                  if (balance!.hasMoneyOnTheWay && !state.hidesBalance) ...[
                    TextSpan(text: Money.dollars(balance.onTheWayUsd), style: _value(context)),
                    const TextSpan(text: ' on the way · '),
                  ],
                  const TextSpan(text: '\$1 = '),
                  TextSpan(text: Money.naira(rate), style: _value(context)),
                ],
              ),
            ),
          ),
      ],
    );
  }

  static TextStyle _value(BuildContext context) =>
      TextStyle(fontWeight: FontWeight.w500, color: context.colors.textPrimary);
}
