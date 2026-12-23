import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// A scannable QR code drawn as dots, with a mark at the centre, as the iPhone's QRCode. The three finder squares
/// stay square, with rounded corners, because round finders scan badly on older cameras. The highest correction
/// level, so the mark over the centre never stops a scan.
class FliqQr extends StatelessWidget {
  const FliqQr({super.key, required this.text, required this.color, this.center, this.label});

  final String text;
  final Color color;
  final Widget? center;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final QrImage image;
    try {
      image = QrImage(QrCode.fromData(data: text, errorCorrectLevel: QrErrorCorrectLevel.H));
    } on Object {
      return const SizedBox.shrink();
    }
    return Semantics(
      label: label ?? 'QR code of the deposit address',
      image: true,
      child: AspectRatio(
        aspectRatio: 1,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(child: CustomPaint(painter: _QrPainter(image, color))),
            ?center,
          ],
        ),
      ),
    );
  }
}

class _QrPainter extends CustomPainter {
  _QrPainter(this.image, this.color);

  final QrImage image;
  final Color color;

  int get _count => image.moduleCount;

  List<(int, int)> get _finders => [(0, 0), (0, _count - 7), (_count - 7, 0)];

  bool _isFinder(int row, int column) =>
      _finders.any((f) => row >= f.$1 && row < f.$1 + 7 && column >= f.$2 && column < f.$2 + 7);

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / _count;
    final fill = Paint()
      ..color = color
      ..isAntiAlias = true;
    for (var row = 0; row < _count; row++) {
      for (var column = 0; column < _count; column++) {
        if (!image.isDark(row, column) || _isFinder(row, column)) continue;
        final dot = Rect.fromLTWH(column * cell, row * cell, cell, cell).deflate(cell * 0.08);
        canvas.drawOval(dot, fill);
      }
    }
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = cell
      ..isAntiAlias = true;
    for (final (row, column) in _finders) {
      final outer = Rect.fromLTWH(column * cell, row * cell, cell * 7, cell * 7);
      canvas
        ..drawRRect(RRect.fromRectAndRadius(outer.deflate(cell / 2), Radius.circular(cell * 1.6)), stroke)
        ..drawRRect(RRect.fromRectAndRadius(outer.deflate(cell * 2), Radius.circular(cell * 0.9)), fill);
    }
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.image != image || old.color != color;
}
