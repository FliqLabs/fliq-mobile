import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class TravellingBorder extends StatefulWidget {
  const TravellingBorder({super.key, required this.tint});

  static const lap = Duration(milliseconds: 2600);

  final Color tint;

  @override
  State<TravellingBorder> createState() => _TravellingBorderState();
}

class _TravellingBorderState extends State<TravellingBorder> with SingleTickerProviderStateMixin {
  late final AnimationController _lap = AnimationController(vsync: this, duration: TravellingBorder.lap);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _lap.stop();
    } else if (!_lap.isAnimating) {
      _lap.repeat();
    }
  }

  @override
  void dispose() {
    _lap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return IgnorePointer(
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _lap,
          builder: (context, _) => CustomPaint(
            painter: _Border(tint: widget.tint, head: context.colors.textPrimary, turn: _lap.value, comet: !still),
          ),
        ),
      ),
    );
  }
}

class _Border extends CustomPainter {
  const _Border({required this.tint, required this.head, required this.turn, required this.comet});

  final Color tint;
  final Color head;
  final double turn;
  final bool comet;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final capsule = RRect.fromRectAndRadius(rect.deflate(0.6), Radius.circular(size.height / 2));
    canvas.drawRRect(
      capsule,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = tint.withValues(alpha: 0.35),
    );
    if (!comet) return;
    final shader = SweepGradient(
      colors: [Colors.transparent, Colors.transparent, tint.withValues(alpha: 0.9), head, Colors.transparent],
      stops: const [0, 0.62, 0.86, 0.97, 1],
      transform: GradientRotation(turn * 2 * pi),
    ).createShader(rect);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(0.9), Radius.circular(size.height / 2)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..shader = shader
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.3),
    );
  }

  @override
  bool shouldRepaint(_Border old) => old.turn != turn || old.tint != tint || old.head != head || old.comet != comet;
}
