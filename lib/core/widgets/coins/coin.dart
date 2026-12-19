import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';

import '../../theme/app_type.dart';

/// What a coin has struck on its side: a stablecoin's logo, or a currency's symbol on silver.
sealed class CoinFace {
  const CoinFace();

  /// The edge of the coin, dark at both ends and light in the middle, so a flat shape reads as round.
  List<Color> get edge;
}

final class TokenFace extends CoinFace {
  const TokenFace(this.token);

  final String token;

  bool get isGem => token == 'USDT';

  @override
  List<Color> get edge => isGem
      ? const [Color(0xFF063F3F), Color(0xFF0C8686), Color(0xFF053333)]
      : const [Color(0xFF10275A), Color(0xFF2F60B4), Color(0xFF0D2049)];

  @override
  bool operator ==(Object other) => other is TokenFace && other.token == token;

  @override
  int get hashCode => token.hashCode;
}

final class CashFace extends CoinFace {
  const CashFace(this.symbol);

  final String symbol;

  @override
  List<Color> get edge => const [Color(0xFF55585E), Color(0xFFADB0B6), Color(0xFF484B51)];

  @override
  bool operator ==(Object other) => other is CashFace && other.symbol == symbol;

  @override
  int get hashCode => symbol.hashCode;
}

const usdc = TokenFace('USDC');
const usdt = TokenFace('USDT');
const naira = CashFace('₦');

/// The pictures struck on coins and shown in coin scenes, decoded once and shared.
abstract final class CoinImages {
  static final _images = <String, ui.Image>{};
  static Future<void>? _loading;

  static const tokens = {'USDC': 'assets/logos/tokens/usdc.png', 'USDT': 'assets/logos/tokens/usdt.png'};
  static const banks = [
    'assets/logos/banks/opay.png',
    'assets/logos/banks/gtbank.png',
    'assets/logos/banks/access-bank.png',
    'assets/logos/banks/kuda.png',
    'assets/logos/banks/moniepoint.png',
  ];

  static ui.Image? token(String name) => _images[tokens[name]];
  static ui.Image? asset(String path) => _images[path];
  static bool get isLoaded => _images.length >= tokens.length + banks.length;

  /// Decodes every picture once. Safe to call again: later calls wait on the first.
  static Future<void> ensure() => _loading ??= _load();

  static Future<void> _load() async {
    for (final path in [...tokens.values, ...banks]) {
      try {
        final data = await rootBundle.load(path);
        final codec = await ui.instantiateImageCodec(Uint8List.sublistView(data));
        _images[path] = (await codec.getNextFrame()).image;
      } on Object {
        // A missing picture leaves a plain coin.
      }
    }
  }
}

/// A coin in space, drawn flat: where it is, and how it is turned. [pitch] leans it back (0 faces the viewer, a quarter
/// turn is edge on), [yaw] spins it around its upright axis and [roll] tips it in the plane of the screen.
class Coin {
  Coin({
    required this.center,
    required this.radius,
    required this.front,
    this.pitch = 0,
    this.yaw = 0,
    this.roll = 0,
    this.turn = 0,
    this.back,
    double? thickness,
    this.opacity = 1,
  }) : thickness = thickness ?? Coin.thicknessFor(radius);

  Offset center;
  double radius;
  double pitch;
  double yaw;
  double roll;

  /// Turns what is struck on the coin, the way a wheel turns: for a coin rolling along on its edge.
  double turn;
  CoinFace front;

  /// Seen once the coin has spun past its edge.
  CoinFace? back;
  double thickness;
  double opacity;

  /// How far a coin lying in a stack leans back: its face shows a little over half as tall as it is wide.
  static final lying = math.acos(0.55);
  static double thicknessFor(double radius) => radius * 0.28;

  /// How much higher each coin of a stack sits than the one under it.
  static double stepFor(double radius) => thicknessFor(radius) * math.sin(lying) + 0.6;

  /// The spin of a standing coin. It lingers on each face.
  static double spin(double seconds) {
    final turn = seconds / 1.9;
    return 2 * math.pi * turn - 0.32 * math.sin(4 * math.pi * turn);
  }

  void paint(Canvas canvas) {
    if (opacity <= 0.01 || radius <= 0.5) return;
    final layered = opacity < 0.99;
    if (layered) {
      canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, opacity));
    }

    final cy = math.cos(yaw), sy = math.sin(yaw), cp = math.cos(pitch), sp = math.sin(pitch);
    final cr = math.cos(roll), sr = math.sin(roll);
    (double, double, double) turned(double x, double y, double z) {
      final x1 = x * cy + z * sy, z1 = -x * sy + z * cy;
      final y2 = y * cp - z1 * sp, z2 = y * sp + z1 * cp;
      return (x1 * cr - y2 * sr, x1 * sr + y2 * cr, z2);
    }

    final across = turned(1, 0, 0), down = turned(0, 1, 0), out = turned(0, 0, 1);
    final facing = out.$3 >= 0;
    final side = facing ? 1.0 : -1.0;
    final depth = Offset(-out.$1 * side * thickness, -out.$2 * side * thickness);
    final a = Offset(across.$1 * side, across.$2 * side);
    final b = Offset(down.$1, down.$2);
    final face = facing ? front : back ?? front;

    final origin = center - depth / 2;
    final near = Float64List.fromList([a.dx, a.dy, 0, 0, b.dx, b.dy, 0, 0, 0, 0, 1, 0, origin.dx, origin.dy, 0, 1]);
    final disc = Rect.fromCircle(center: Offset.zero, radius: radius);
    final nearFace = (Path()..addOval(disc)).transform(near);
    final farFace = nearFace.shift(depth);

    final length = depth.distance;
    if (length > 0.2) {
      final normal = Offset(-depth.dy / length, depth.dx / length);
      final angle = math.atan2(b.dx * normal.dx + b.dy * normal.dy, a.dx * normal.dx + a.dy * normal.dy);
      final reach = Offset(
        (math.cos(angle) * a.dx + math.sin(angle) * b.dx) * radius,
        (math.cos(angle) * a.dy + math.sin(angle) * b.dy) * radius,
      );
      final walls = Path()
        ..moveTo(origin.dx + reach.dx, origin.dy + reach.dy)
        ..lineTo(origin.dx - reach.dx, origin.dy - reach.dy)
        ..lineTo(origin.dx - reach.dx + depth.dx, origin.dy - reach.dy + depth.dy)
        ..lineTo(origin.dx + reach.dx + depth.dx, origin.dy + reach.dy + depth.dy)
        ..close();
      final shade = Paint()..shader = ui.Gradient.linear(center - reach, center + reach, face.edge, const [0, 0.5, 1]);
      canvas
        ..drawPath(farFace, shade)
        ..drawPath(walls, shade)
        ..drawPath(
          farFace,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(radius * 0.035, 0.4)
            ..color = const Color(0x80000000),
        )
        ..drawPath(walls, shade);
    }

    canvas
      ..save()
      ..transform(near);
    _strike(canvas, face, disc);
    canvas
      ..restore()
      ..drawPath(
        nearFace,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(radius * 0.025, 0.4)
          ..color = Color.fromRGBO(255, 255, 255, face is CashFace ? 0.75 : 0.35),
      );
    if (layered) canvas.restore();
  }

  void _strike(Canvas canvas, CoinFace face, Rect disc) {
    final round = Path()..addOval(disc);
    switch (face) {
      case TokenFace(:final token, :final isGem):
        canvas.drawPath(round, Paint()..color = isGem ? const Color(0xFFF3F6F6) : const Color(0xFF2775CA));
        final image = CoinImages.token(token);
        canvas
          ..save()
          ..clipPath(round)
          ..rotate(turn);
        if (image != null) {
          // The logo art leaves a margin around its disc, so it is drawn a little larger than the coin.
          final art = disc.inflate(radius * 0.19);
          canvas.drawImageRect(
            image,
            Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
            art,
            Paint()..filterQuality = FilterQuality.medium,
          );
        } else {
          _symbol(canvas, r'$', const Color(0xFFFFFFFF), radius * 1.1);
        }
        canvas
          ..restore()
          ..drawPath(
            round,
            Paint()
              ..shader = ui.Gradient.linear(
                disc.topLeft,
                disc.bottomRight,
                const [Color(0x42FFFFFF), Color(0x00FFFFFF), Color(0x38000000)],
                const [0, 0.5, 1],
              ),
          );
      case CashFace(:final symbol):
        canvas
          ..drawPath(
            round,
            Paint()
              ..shader = ui.Gradient.linear(
                disc.topLeft,
                disc.bottomRight,
                const [Color(0xFFF7F8FA), Color(0xFFD5D8DC), Color(0xFFB2B5BB)],
                const [0, 0.5, 1],
              ),
          )
          ..drawOval(
            disc.deflate(radius * 0.13),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = radius * 0.035
              ..color = const Color(0x1A000000),
          );
        final size =
            radius *
            (symbol.length == 1
                ? 1.12
                : symbol.length == 2
                ? 0.8
                : 0.62);
        canvas
          ..save()
          ..rotate(turn)
          ..translate(radius * 0.02, radius * 0.05);
        _symbol(canvas, symbol, const Color(0xCCFFFFFF), size);
        canvas.translate(-radius * 0.02, -radius * 0.05);
        _symbol(canvas, symbol, const Color(0xFF4B4E54), size);
        canvas.restore();
    }
  }

  static final _symbols = <(String, int, int), TextPainter>{};

  static void _symbol(Canvas canvas, String text, Color color, double size) {
    final key = (text, color.toARGB32(), (size * 4).round());
    final painter = _symbols.putIfAbsent(
      key,
      () => TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: AppType.family,
            fontSize: size,
            fontWeight: FontWeight.w700,
            color: color,
            height: 1,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(),
    );
    if (_symbols.length > 200) _symbols.remove(_symbols.keys.first);
    painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
  }
}

abstract final class CoinMath {
  static double smooth(double x) {
    final t = x.clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  static double mix(double a, double b, double t) => a + (b - a) * t;
}
