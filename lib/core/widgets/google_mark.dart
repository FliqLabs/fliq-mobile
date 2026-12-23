import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Google's four-colour "G", drawn so it never loads or pops in, like [FliqIcon].
class GoogleMark extends StatelessWidget {
  const GoogleMark({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) =>
      ExcludeSemantics(child: SizedBox.square(dimension: size, child: const CustomPaint(painter: _GoogleMarkPainter())));
}

class _GoogleMarkPainter extends CustomPainter {
  const _GoogleMarkPainter();

  static const _blue = Color(0xFF4285F4);
  static const _green = Color(0xFF34A853);
  static const _yellow = Color(0xFFFBBC05);
  static const _red = Color(0xFFEA4335);

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.19;
    final centre = size.center(Offset.zero);
    final ring = Rect.fromCircle(center: centre, radius: size.width / 2 - stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    // Angles run clockwise from 3 o'clock. The ring opens between half past one and three, where the bar meets it.
    const eighth = math.pi / 4;
    const quarter = math.pi / 2;
    for (final (colour, start, sweep) in [
      (_blue, 0.0, eighth),
      (_green, eighth, quarter),
      (_yellow, 3 * eighth, quarter),
      (_red, 5 * eighth, quarter),
    ]) {
      canvas.drawArc(ring, start, sweep, false, paint..color = colour);
    }
    canvas.drawRect(Rect.fromLTWH(centre.dx, centre.dy - stroke / 2, size.width / 2, stroke), Paint()..color = _blue);
  }

  @override
  bool shouldRepaint(_GoogleMarkPainter oldDelegate) => false;
}
