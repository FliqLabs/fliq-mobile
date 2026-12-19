import 'package:flutter/material.dart';

import '../../../../core/format/names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/institution_logo.dart';
import '../../../pay/domain/entities/payee.dart';

/// The account the money goes to, as a chip at the top of the amount.
class AccountChip extends StatelessWidget {
  const AccountChip({super.key, required this.payee});

  final BankPayee payee;

  @override
  Widget build(BuildContext context) => Glass(
    height: 36,
    padding: const EdgeInsets.only(left: 4, right: 14),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        InstitutionLogo(name: payee.bankName, logoKey: payee.logoKey, size: 28),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            Names.titleCase(payee.accountName),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textPrimary),
          ),
        ),
      ],
    ),
  );
}
