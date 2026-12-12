import 'package:flutter/material.dart';

import '../../../../core/format/names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/institution_logo.dart';
import '../../../../core/widgets/person_avatar.dart';
import '../../domain/entities/payee.dart';

class PayeeHeader extends StatelessWidget {
  const PayeeHeader({super.key, required this.payee});

  final Payee payee;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      switch (payee) {
        PersonPayee(:final handle, :final displayName, :final photoUrl) => PersonAvatar(
          name: displayName ?? handle,
          photoUrl: photoUrl,
          size: 56,
        ),
        BankPayee(:final bankName, :final logoKey) => InstitutionLogo(name: bankName, logoKey: logoKey, size: 56),
      },
      const SizedBox(height: 10),
      Text(Names.titleCase(payee.name), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
      const SizedBox(height: 2),
      Text(payee.detail, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
    ],
  );
}
