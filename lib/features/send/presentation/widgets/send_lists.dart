import 'package:flutter/material.dart';

import '../../../../core/format/names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/institution_logo.dart';
import '../../../../core/widgets/list_row.dart';
import '../../../../core/widgets/person_avatar.dart';
import '../../domain/entities/fliq_person.dart';
import '../../domain/entities/saved_bank.dart';
import '../../domain/entities/saved_wallet.dart';
import '../../domain/entities/wallet_chain.dart';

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

/// A saved wallet: the wallet mark with its network's logo, the name the user gave it and the short address.
class WalletRow extends StatelessWidget {
  const WalletRow({super.key, required this.wallet, required this.onTap});

  final SavedWallet wallet;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListRow(
    title: wallet.label,
    subtitle: wallet.shortAddress,
    leading: WalletMark(chain: wallet.network),
    onTap: onTap,
  );
}

/// The wallet icon in a round mark, with the network's logo on its corner.
class WalletMark extends StatelessWidget {
  const WalletMark({super.key, this.chain, this.size = 40});

  final WalletChain? chain;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: context.colors.surfaceRaised, shape: BoxShape.circle),
          child: FliqIcon('wallet.bifold', size: size * 0.42, color: context.colors.textPrimary),
        ),
        if (chain case final chain?)
          Positioned(
            right: -2,
            bottom: -2,
            child: ClipOval(
              child: Image.asset(chain.logo, width: size * 0.38, height: size * 0.38),
            ),
          ),
      ],
    ),
  );
}
