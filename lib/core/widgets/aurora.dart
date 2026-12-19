import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class Aurora extends StatefulWidget {
  const Aurora({super.key, this.accent, this.strength = 1});

  static const drift = Duration(seconds: 9);
  static const tint = Duration(milliseconds: 400);

  final Color? accent;
  final double strength;

  @override
  State<Aurora> createState() => _AuroraState();
}

class _AuroraState extends State<Aurora> with SingleTickerProviderStateMixin {
  late final AnimationController _drift = AnimationController(vsync: this, duration: Aurora.drift);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _drift.stop();
    } else if (!_drift.isAnimating) {
      _drift.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // On a white ground the glow is softer, so text over it keeps its contrast.
    final strength = context.colors.isDark ? widget.strength : widget.strength * 0.5;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: Transform.translate(
          offset: const Offset(0, -120),
          child: SizedBox(
            height: 520,
            width: double.infinity,
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (rect) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.black, Color(0xE0000000), Colors.transparent],
              ).createShader(rect),
              child: TweenAnimationBuilder<Color?>(
                tween: ColorTween(end: widget.accent?.withValues(alpha: 0.35) ?? Colors.transparent),
                duration: Aurora.tint,
                curve: Curves.easeInOut,
                builder: (context, accent, _) => AnimatedBuilder(
                  animation: _drift,
                  builder: (context, _) {
                    final t = Curves.easeInOut.transform(_drift.value);
                    return Transform.translate(
                      offset: Offset(-26 * t, 14 * t),
                      child: Transform.scale(
                        scale: 1 + 0.08 * t,
                        child: ImageFiltered(
                          imageFilter: ImageFilter.blur(sigmaX: 58, sigmaY: 58, tileMode: TileMode.decal),
                          child: CustomPaint(
                            size: Size.infinite,
                            painter: _Blobs([
                              (const Color(0xFF1E2CFF).withValues(alpha: 0.75 * strength), 0.22, 0.38, 260.0),
                              (const Color(0xFF7158FF).withValues(alpha: 0.7 * strength), 0.7, 0.3, 300.0),
                              (const Color(0xFFC9AAFF).withValues(alpha: 0.45 * strength), 0.52, 0.62, 240.0),
                              (accent ?? Colors.transparent, 0.85, 0.7, 220.0),
                            ]),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Blobs extends CustomPainter {
  const _Blobs(this.blobs);

  final List<(Color, double, double, double)> blobs;

  @override
  void paint(Canvas canvas, Size size) {
    for (final (color, x, y, diameter) in blobs) {
      if (color.a == 0) continue;
      final center = Offset(size.width * x, size.height * y);
      canvas.drawOval(
        Rect.fromCenter(center: center, width: diameter, height: diameter * 0.75),
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_Blobs old) => old.blobs != blobs;
}
