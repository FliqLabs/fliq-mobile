import 'package:flutter/material.dart';

import '../../../../core/format/money.dart';
import '../../../../core/theme/app_colors.dart';
import '../cubit/home_cubit.dart';

class BalanceView extends StatelessWidget {
  const BalanceView({super.key, required this.state, required this.onToggleHidden});

  static const hidden = '••••';

  final HomeState state;
  final VoidCallback onToggleHidden;

  @override
  Widget build(BuildContext context) {
    final balance = state.balance;
    final naira = balance?.aboutNaira;
    return Column(
      children: [
        TextButton.icon(
          onPressed: onToggleHidden,
          iconAlignment: IconAlignment.end,
          icon: Icon(
            state.hidesBalance ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            size: 18,
            color: AppColors.textSecondary,
          ),
          label: const Text('Balance', style: TextStyle(fontSize: 14, color: AppColors.textSecondary)),
        ),
        const SizedBox(height: 10),
        Text(
          balance == null ? '\$0.00' : (state.hidesBalance ? hidden : Money.dollars(balance.usd)),
          style: TextStyle(
            fontSize: 64,
            fontWeight: FontWeight.w300,
            letterSpacing: -0.8,
            color: balance == null ? AppColors.textDisabled : AppColors.textPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        if (naira != null && !state.hidesBalance)
          Container(
            margin: const EdgeInsets.only(top: 14),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(18)),
            child: Text(
              'About ${Money.naira(naira)} today',
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ),
        if (balance?.hasMoneyOnTheWay ?? false)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              '${Money.dollars(balance!.onTheWayUsd)} on the way',
              style: const TextStyle(fontSize: 13, color: AppColors.textTertiary),
            ),
          ),
      ],
    );
  }
}
