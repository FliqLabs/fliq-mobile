import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../cash_out/domain/entities/payout_country.dart';
import '../../../send/domain/entities/saved_bank.dart';

/// One account on Your accounts: its first letter, the name the bank gave, the bank and the last four digits.
class AccountCard extends StatelessWidget {
  const AccountCard({super.key, required this.bank, this.onHold, this.badge});

  final SavedBank bank;
  final VoidCallback? onHold;
  final String? badge;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Pressable(
      scale: 0.98,
      onLongPress: onHold,
      child: Container(
        height: 66,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(color: context.colors.surface, borderRadius: BorderRadius.circular(14)),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: context.colors.surfaceRaised, shape: BoxShape.circle),
              child: Text(
                bank.accountName.isEmpty ? '' : bank.accountName[0],
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: context.colors.textPrimary),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    bank.accountName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: context.colors.textPrimary),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${bank.bankName} ···${bank.last4} · ${PayoutCountry.of(bank.country).name}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: context.colors.textSecondary),
                  ),
                ],
              ),
            ),
            if (badge != null)
              Container(
                height: 24,
                padding: const EdgeInsets.symmetric(horizontal: 9),
                alignment: Alignment.center,
                decoration: ShapeDecoration(color: context.colors.rowDivider, shape: const StadiumBorder()),
                child: Text(
                  badge!,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: context.colors.textSecondary),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
