import 'package:flutter/material.dart';

import '../../../../core/format/names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/institution_logo.dart';
import '../../../../core/widgets/list_row.dart';
import '../../../../core/widgets/person_avatar.dart';
import '../../domain/entities/fliq_person.dart';
import '../../domain/entities/saved_bank.dart';

class BankRow extends StatelessWidget {
  const BankRow({super.key, required this.bank, required this.onTap, this.onLongPress, this.showsDivider = true});

  final SavedBank bank;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool showsDivider;

  @override
  Widget build(BuildContext context) => ListRow(
    title: Names.titleCase(bank.accountName),
    subtitle: [if (bank.isOwn) 'Your account', bank.bankName, bank.last4].join(' · '),
    leading: InstitutionLogo(name: bank.bankName, logoKey: bank.logoKey),
    onTap: onTap,
    onLongPress: onLongPress,
    showsDivider: showsDivider,
  );
}

class PersonRow extends StatelessWidget {
  const PersonRow({super.key, required this.person, required this.onTap});

  final FliqPerson person;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListRow(
    title: '@${person.handle}',
    subtitle: person.displayName ?? 'On fliq',
    leading: PersonAvatar(name: person.displayName ?? person.handle, photoUrl: person.photoUrl, size: 40),
    onTap: onTap,
  );
}

class NoteRow extends StatelessWidget {
  const NoteRow(this.text, {super.key, this.isBusy = false});

  final String text;
  final bool isBusy;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20),
    child: Row(
      children: [
        if (isBusy) ...[
          SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(strokeWidth: 2, color: context.colors.textPrimary),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Text(text, style: TextStyle(fontSize: 15, color: context.colors.textSecondary)),
        ),
      ],
    ),
  );
}
