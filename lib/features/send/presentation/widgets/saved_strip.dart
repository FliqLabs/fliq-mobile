import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/institution_logo.dart';
import '../../../../core/widgets/pressable.dart';
import '../../domain/entities/saved_bank.dart';

/// Up to this many saved accounts read fine as a list. Past it the list would push everything else off the screen, so
/// the section becomes a sideways row of round chips, like the people on Home. The same rule as the iPhone's Send.
const savedRowLimit = 3;

/// Saved accounts as a sideways row: the bank's logo with the first name under it, and a dashed New chip at the end.
class SavedStrip extends StatelessWidget {
  const SavedStrip({super.key, required this.banks, required this.onPick, required this.onNew, this.onHold});

  final List<SavedBank> banks;
  final ValueChanged<SavedBank> onPick;
  final VoidCallback onNew;
  final ValueChanged<SavedBank>? onHold;

  /// "Oyeyipo Emmanuel Olanrewaju" is one chip wide as "Oyeyipo".
  static String firstName(String accountName) {
    final first = accountName.trim().split(' ').where((word) => word.isNotEmpty).firstOrNull;
    if (first == null) return accountName;
    return first[0].toUpperCase() + first.substring(1).toLowerCase();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 4),
    child: SizedBox(
      height: 84,
      child: ListView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: const EdgeInsets.symmetric(horizontal: 2),
        children: [
          for (final bank in banks)
            SavedChip(
              label: firstName(bank.accountName),
              mark: InstitutionLogo(name: bank.bankName, logoKey: bank.logoKey, size: 56),
              onTap: () => onPick(bank),
              onLongPress: onHold == null || bank.isOwn ? null : () => onHold!(bank),
            ),
          NewChip(onTap: onNew),
        ],
      ),
    ),
  );
}

/// Any saved things as a sideways row of chips, ending in New.
class ChipStrip extends StatelessWidget {
  const ChipStrip({super.key, required this.chips, required this.onNew});

  final List<Widget> chips;
  final VoidCallback onNew;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 4),
    child: SizedBox(
      height: 84,
      child: ListView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: const EdgeInsets.symmetric(horizontal: 2),
        children: [
          ...chips,
          NewChip(onTap: onNew),
        ],
      ),
    ),
  );
}

/// The dashed New chip at the end of a strip.
class NewChip extends StatelessWidget {
  const NewChip({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SavedChip(
    label: 'New',
    mark: Container(
      width: 56,
      height: 56,
      alignment: Alignment.center,
      child: CustomPaint(
        painter: _DashedRing(context.colors.hairline),
        child: Center(child: FliqIcon('plus', size: 22, color: context.colors.textSecondary)),
      ),
    ),
    onTap: onTap,
  );
}

class SavedChip extends StatelessWidget {
  const SavedChip({super.key, required this.label, required this.mark, required this.onTap, this.onLongPress});

  final String label;
  final Widget mark;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    onLongPress: onLongPress,
    child: Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: SizedBox(
        width: 64,
        child: Padding(
          padding: const EdgeInsets.only(right: 16),
          child: Column(
            children: [
              SizedBox.square(dimension: 56, child: mark),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: context.colors.textPrimary),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _DashedRing extends CustomPainter {
  _DashedRing(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final rect = Rect.fromLTWH(0.75, 0.75, size.width - 1.5, size.height - 1.5);
    final length = 3.14159 * rect.width;
    final dashes = (length / 8).round();
    final sweep = 2 * 3.14159 / dashes;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(rect, i * sweep, sweep / 2, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DashedRing old) => old.color != color;
}
