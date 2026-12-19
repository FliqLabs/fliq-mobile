import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_type.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/institution_logo.dart';
import '../../../../core/widgets/nigeria_flag.dart';
import '../../../../core/widgets/person_avatar.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../receive/presentation/widgets/chain_logo.dart';
import '../../domain/entities/activity_line.dart';

Color toneColor(BuildContext context, StatusTone tone) => switch (tone) {
  StatusTone.good => context.colors.confirmed,
  StatusTone.quiet => context.colors.textSecondary,
  StatusTone.warning => context.colors.warning,
  StatusTone.danger => context.colors.danger,
};

/// One row: mark, who and when on the left, the amount over "$50.00 · Paid" on the right.
class ActivityRow extends StatelessWidget {
  const ActivityRow({super.key, required this.line, this.onTap, this.boxed = true, this.compact = false});

  final ActivityLine line;
  final VoidCallback? onTap;
  final bool boxed;

  /// One line each for the name and the detail, as on Home.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final lines = compact ? 1 : 2;
    final refused = line.outcome == ActivityOutcome.refused;
    return Pressable(
      scale: 0.98,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 74),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: boxed
            ? BoxDecoration(color: context.colors.surface, borderRadius: BorderRadius.circular(20))
            : null,
        child: Row(
          children: [
            ActivityMark(badge: line.badge, moving: line.isMoving),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    line.title,
                    maxLines: lines,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: context.colors.textPrimary),
                  ),
                  const SizedBox(height: 4),
                  Text(line.subtitle, maxLines: lines, overflow: TextOverflow.ellipsis, style: AppType.detail(context)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  line.amount,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    fontFeatures: AppType.tabular,
                    color: refused ? context.colors.textTertiary : context.colors.textPrimary,
                    decoration: refused ? TextDecoration.lineThrough : null,
                    decorationColor: context.colors.textTertiary,
                  ),
                ),
                const SizedBox(height: 4),
                Text.rich(
                  TextSpan(
                    children: [
                      if (line.dollars case final dollars?)
                        TextSpan(
                          text: '$dollars · ',
                          style: TextStyle(color: context.colors.textTertiary),
                        ),
                      TextSpan(
                        text: line.statusText,
                        style: TextStyle(color: toneColor(context, line.tone)),
                      ),
                    ],
                  ),
                  style: const TextStyle(fontSize: 13, fontFeatures: AppType.tabular),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The bank's logo, the person's photo, the coin's network, the flag for a bank deposit, or an arrow. While the
/// money is on its way, a ring turns around it.
class ActivityMark extends StatelessWidget {
  const ActivityMark({super.key, required this.badge, this.size = 44, this.moving = false});

  final ActivityBadge badge;
  final double size;
  final bool moving;

  @override
  Widget build(BuildContext context) {
    if (!moving) return _mark(context, size);
    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          _mark(context, size - 8),
          Positioned.fill(child: _SpinningRing(size: size)),
        ],
      ),
    );
  }

  Widget _mark(BuildContext context, double size) => switch (badge) {
    BankBadge(:final name, :final logoKey) => SizedBox.square(
      dimension: size,
      child: Center(
        child: InstitutionLogo(name: name, logoKey: logoKey, size: size * 0.82),
      ),
    ),
    SourceBadge(:final source) => SizedBox.square(
      dimension: size,
      child: Center(
        child: ChainLogo(source: source, size: size * 0.9),
      ),
    ),
    NigerianBankBadge() => NigeriaFlag(size: size),
    IncomingBadge() => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: context.colors.surfaceRaised, shape: BoxShape.circle),
      child: FliqIcon('arrow.down', size: size * 0.4, color: context.colors.confirmed),
    ),
    PersonBadge(:final name, :final photoUrl, :final incoming) => SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          PersonAvatar(name: name, photoUrl: photoUrl, size: size),
          Positioned(
            right: -3,
            bottom: -3,
            child: Container(
              width: size * 0.4,
              height: size * 0.4,
              decoration: BoxDecoration(
                color: context.colors.surfaceRaised,
                shape: BoxShape.circle,
                border: Border.all(color: context.colors.surface, width: 2),
              ),
              child: FliqIcon(
                incoming ? 'arrow.down' : 'arrow.up',
                size: size * 0.22,
                color: incoming ? context.colors.confirmed : context.colors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    ),
  };
}

/// A white arc turning around a mark: the money is on its way.
class _SpinningRing extends StatefulWidget {
  const _SpinningRing({required this.size});

  final double size;

  @override
  State<_SpinningRing> createState() => _SpinningRingState();
}

class _SpinningRingState extends State<_SpinningRing> with SingleTickerProviderStateMixin {
  late final _turn = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat();

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'On its way',
    child: RotationTransition(
      turns: _turn,
      child: CustomPaint(painter: _ArcPainter(context.colors.textPrimary)),
    ),
  );
}

class _ArcPainter extends CustomPainter {
  _ArcPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawArc((Offset.zero & size).deflate(1.25), -math.pi / 2, math.pi * 2 * 0.7, false, paint);
  }

  @override
  bool shouldRepaint(_ArcPainter oldDelegate) => oldDelegate.color != color;
}
