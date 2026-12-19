import 'package:flutter/widgets.dart';
import 'package:path_parsing/path_parsing.dart';

import 'fliq_icon_data.dart';

/// The app's icons, the same as the iPhone's: Hugeicons Stroke Rounded (MIT), named after the SF Symbol each one
/// replaces, so `FliqIcon('paperplane')` reads like the iPhone's `Icon("paperplane")`. Drawn straight from their
/// paths in the icon's colour (the surrounding [IconTheme] unless [color] is given), so they never load or pop in.
class FliqIcon extends StatelessWidget {
  const FliqIcon(this.name, {super.key, this.size, this.color, this.semanticLabel})
    : assert(name != '', 'An icon needs a name');

  final String name;

  /// The surrounding [IconTheme]'s size unless given.
  final double? size;
  final Color? color;
  final String? semanticLabel;

  /// Every name there is an icon for.
  static Iterable<String> get names => fliqIconStrokes.keys;

  static bool has(String name) => fliqIconStrokes.containsKey(name);

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? IconTheme.of(context).color ?? const Color(0xFF000000);
    final side = size ?? IconTheme.of(context).size ?? 24;
    // Like Material's Icon: a box forced bigger keeps the drawing at its size, in the middle.
    final drawn = SizedBox.square(
      dimension: side,
      child: Center(
        child: SizedBox.square(
          dimension: side,
          child: CustomPaint(painter: _IconPainter(name, color)),
        ),
      ),
    );
    return semanticLabel == null ? ExcludeSemantics(child: drawn) : Semantics(label: semanticLabel, child: drawn);
  }
}

class _IconPainter extends CustomPainter {
  _IconPainter(this.name, this.color);

  final String name;
  final Color color;

  static final _paths = <String, List<(Path, bool)>>{};

  static List<(Path, bool)> _strokes(String name) => _paths.putIfAbsent(name, () {
    final strokes = fliqIconStrokes[name];
    assert(strokes != null, 'No icon named $name');
    return [for (final (data, round) in strokes ?? const <(String, bool)>[]) (_PathMaker.from(data), round)];
  });

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 24;
    canvas
      ..save()
      ..scale(scale);
    for (final (path, round) in _strokes(name)) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..strokeCap = round ? StrokeCap.round : StrokeCap.butt
          ..strokeJoin = StrokeJoin.round
          ..color = color
          ..isAntiAlias = true,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_IconPainter old) => old.name != name || old.color != color;
}

class _PathMaker extends PathProxy {
  final path = Path();

  static Path from(String data) {
    final maker = _PathMaker();
    writeSvgPathDataToPath(data, maker);
    return maker.path;
  }

  @override
  void close() => path.close();

  @override
  void cubicTo(double x1, double y1, double x2, double y2, double x3, double y3) =>
      path.cubicTo(x1, y1, x2, y2, x3, y3);

  @override
  void lineTo(double x, double y) => path.lineTo(x, y);

  @override
  void moveTo(double x, double y) => path.moveTo(x, y);
}

/// The keypad's delete key, drawn in the same 1.5 point rounded stroke as Hugeicons, which has no backspace glyph. The
/// same drawing as the iPhone's.
class BackspaceGlyph extends StatelessWidget {
  const BackspaceGlyph({super.key, this.size = 26, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _BackspacePainter(color ?? IconTheme.of(context).color ?? const Color(0xFF000000))),
    ),
  );
}

class _BackspacePainter extends CustomPainter {
  _BackspacePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 24;
    final body = Path()
      ..moveTo(8.5 * u, 5 * u)
      ..lineTo(19 * u, 5 * u)
      ..quadraticBezierTo(21.5 * u, 5 * u, 21.5 * u, 7.5 * u)
      ..lineTo(21.5 * u, 16.5 * u)
      ..quadraticBezierTo(21.5 * u, 19 * u, 19 * u, 19 * u)
      ..lineTo(8.5 * u, 19 * u)
      ..lineTo(2.5 * u, 12 * u)
      ..close();
    final cross = Path()
      ..moveTo(11.5 * u, 9.5 * u)
      ..lineTo(16.5 * u, 14.5 * u)
      ..moveTo(16.5 * u, 9.5 * u)
      ..lineTo(11.5 * u, 14.5 * u);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 * u
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    canvas
      ..drawPath(body, paint)
      ..drawPath(cross, paint);
  }

  @override
  bool shouldRepaint(_BackspacePainter old) => old.color != color;
}
