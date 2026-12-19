import 'package:flutter/material.dart';

import '../../../../core/format/names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/institution_logo.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../send/domain/entities/saved_bank.dart';

class AccountCard extends StatelessWidget {
  const AccountCard({super.key, required this.bank, required this.onTap, this.badge});

  final SavedBank bank;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Pressable(
      scale: 0.98,
      onTap: onTap,
      onLongPress: onTap,
      child: Container(
        height: 66,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(color: context.colors.surface, borderRadius: BorderRadius.circular(14)),
        child: Row(
          children: [
            InstitutionLogo(name: bank.bankName, logoKey: bank.logoKey, size: 38),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    Names.titleCase(bank.accountName),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${bank.bankName} ···${bank.last4} · Nigeria',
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
