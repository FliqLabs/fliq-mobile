import 'package:flutter/material.dart';

import '../../../../core/format/names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_type.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/institution_logo.dart';
import '../../../../core/widgets/person_avatar.dart';
import '../../domain/entities/payee.dart';

class PayeeMark extends StatelessWidget {
  const PayeeMark({super.key, required this.payee, this.size = 40});

  final Payee payee;
  final double size;

  @override
  Widget build(BuildContext context) => switch (payee) {
    PersonPayee(:final handle, :final displayName, :final photoUrl) => PersonAvatar(
      name: displayName ?? handle,
      photoUrl: photoUrl,
      size: size,
    ),
    BankPayee(:final bankName, :final logoKey) => InstitutionLogo(name: bankName, logoKey: logoKey, size: size),
    WalletPayee() => Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: context.colors.surfaceRaised, shape: BoxShape.circle),
      child: FliqIcon('wallet.bifold', size: size * 0.42, color: context.colors.textPrimary),
    ),
  };
}

class PayeeHeader extends StatelessWidget {
  const PayeeHeader({super.key, required this.payee});

  final Payee payee;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: context.colors.surface, borderRadius: BorderRadius.circular(16)),
    child: Row(
      children: [
        PayeeMark(payee: payee),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                Names.titleCase(payee.name),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppType.title(context),
              ),
              const SizedBox(height: 2),
              Text(payee.detail, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppType.detail(context)),
            ],
          ),
        ),
      ],
    ),
  );
}
