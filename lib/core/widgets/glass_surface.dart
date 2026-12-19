import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// The iPhone's Liquid Glass, as close as Android draws it cheaply: what is behind shows through blurred, under a tint,
/// with a soft highlight along the top edge and a hairline rim that catches the light. One blur per surface, clipped to
/// its shape, so a screen with a few buttons stays smooth.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.borderRadius,
    required this.tint,
    required this.child,
    this.outline,
    this.blur = 14,
    this.highlight = 0.22,
  });

  final BorderRadius borderRadius;

  /// The colour the glass is tinted with, its alpha the density.
  final Color tint;

  /// A drawn outline, for the clear glass of a secondary button.
  final Color? outline;
  final double blur;

  /// How bright the top edge's light is.
  final double highlight;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final rim = outline;
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            color: tint,
            // The sheen: light falling on the upper half, gone by the middle.
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: const [0, 0.5, 1],
              colors: [
                Color.alphaBlend(Colors.white.withValues(alpha: highlight * 0.45), tint),
                tint,
                // Light glass needs no shade at the foot: it would read grey.
                if (tint.computeLuminance() > 0.5)
                  tint
                else
                  Color.alphaBlend(Colors.black.withValues(alpha: 0.04), tint),
              ],
            ),
          ),
          child: CustomPaint(
            foregroundPainter: _RimPainter(borderRadius, highlight: highlight, outline: rim),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// The rim: brighter at the top left where the light comes from, fading round to the bottom.
class _RimPainter extends CustomPainter {
  _RimPainter(this.radius, {required this.highlight, this.outline});

  final BorderRadius radius;
  final double highlight;
  final Color? outline;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(0.5);
    final shape = radius.toRRect(rect);
    if (outline case final color?) {
      canvas.drawRRect(
        shape,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = color,
      );
    }
    canvas.drawRRect(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: highlight * 1.6),
            Colors.white.withValues(alpha: highlight * 0.2),
            Colors.white.withValues(alpha: highlight * 0.7),
          ],
          stops: const [0, 0.55, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_RimPainter old) => old.highlight != highlight || old.outline != outline || old.radius != radius;
}

extension GlassTints on FliqColors {
  /// The main action's glass: near black in light, near white in dark, dense enough that its label keeps strong
  /// contrast. The iPhone's `primaryGlassTint`.
  Color get primaryGlass => isDark ? Colors.white.withValues(alpha: 0.95) : Colors.black.withValues(alpha: 0.85);

  /// Clear glass for a secondary action.
  Color get clearGlass => isDark ? Colors.white.withValues(alpha: 0.08) : Colors.white.withValues(alpha: 0.55);
}
