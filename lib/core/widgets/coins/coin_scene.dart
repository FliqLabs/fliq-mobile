import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'coin.dart';

typedef CoinDraw = void Function(Canvas canvas, Size size, double seconds);

/// A small moving picture made of coins. It picks up where it stopped when it is shown again, and holds still on
/// [still] seconds for anyone who asked for less motion.
class CoinScene extends StatefulWidget {
  const CoinScene({super.key, required this.draw, this.isRunning = true, this.still = 3});

  final CoinDraw draw;
  final bool isRunning;
  final double still;

  @override
  State<CoinScene> createState() => _CoinSceneState();
}

class _CoinSceneState extends State<CoinScene> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final _seconds = ValueNotifier(0.0);
  Duration? _last;

  @override
  void initState() {
    super.initState();
    if (!CoinImages.isLoaded) CoinImages.ensure().then((_) => mounted ? setState(() {}) : null);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(CoinScene old) {
    super.didUpdateWidget(old);
    _sync();
  }

  bool get _reduced => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  void _sync() {
    final run = widget.isRunning && !_reduced;
    if (run && !_ticker.isActive) {
      _last = null;
      _ticker.start();
    } else if (!run && _ticker.isActive) {
      _ticker.stop();
    }
  }

  /// Counts only the time the scene was drawn: a long gap between frames means it was out of sight.
  void _tick(Duration elapsed) {
    final last = _last;
    _last = elapsed;
    if (last == null) return;
    final gap = (elapsed - last).inMicroseconds / 1e6;
    _seconds.value += math.min(math.max(gap, 0), 0.1);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _seconds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _ScenePainter(widget.draw, _seconds, still: _reduced ? widget.still : null),
          size: Size.infinite,
        ),
      ),
    ),
  );
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.draw, this.seconds, {this.still}) : super(repaint: seconds);

  final CoinDraw draw;
  final ValueNotifier<double> seconds;
  final double? still;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    draw(canvas, size, still ?? seconds.value);
  }

  @override
  bool shouldRepaint(_ScenePainter old) => old.draw != draw || old.still != still;
}

/// Coins rolling from one place to another, one after the other. Partway, each hops and lands as the other money.
class CoinCrossing {
  const CoinCrossing({
    required this.from,
    required this.to,
    required this.radius,
    required this.start,
    required this.end,
    this.fadesIn = false,
    this.turnsAt = 0.38,
  });

  static const every = 1.3;
  static const takes = 3.4;

  final CoinFace from;
  final CoinFace to;
  final double radius;
  final Offset start;
  final Offset end;
  final bool fadesIn;
  final double turnsAt;

  List<Coin> coins(double t) {
    if (t < 0) return const [];
    final newest = (t / every).floor();
    final oldest = math.max(0, ((t - takes) / every).ceil());
    if (oldest > newest) return const [];
    return [for (var i = oldest; i <= newest; i++) _coin((t - i * every) / takes)];
  }

  Coin _coin(double p) {
    final x = CoinMath.mix(start.dx, end.dx, p);
    final flip = ((p - turnsAt) / 0.24).clamp(0.0, 1.0);
    final hop = math.sin(flip * math.pi) * radius * 1.1;
    return Coin(
      center: Offset(x, CoinMath.mix(start.dy, end.dy, p) - hop),
      radius: radius,
      front: from,
      back: to,
      pitch: 0.16,
      yaw: math.pi * CoinMath.smooth(flip),
      turn: (x - start.dx) / radius,
      opacity: fadesIn ? math.min(1, p / 0.12) : 1,
    );
  }

  /// How many coins have reached the end, and how long ago the last one did.
  static (int, double) arrived(double t) {
    if (t < takes) return (0, double.infinity);
    final since = t - takes;
    return ((since / every).floor() + 1, since % every);
  }
}

/// Coins that drop in, bounce once or twice and come to rest in a heap, then fall away to make room for the next lot.
class CoinHeap {
  const CoinHeap({required this.size, required this.radius});

  static const lasts = 6.2;
  static const _leaves = 5.3;
  static const _faces = [usdc, naira, usdt, usdc, naira];
  static const _tilts = [-0.25, 0.14, 0.3, 0.1, -0.2];

  final Size size;
  final double radius;

  List<Coin> coins(double time) {
    final t = time % lasts;
    final floor = size.height - radius - 13;
    final middle = size.width - radius * 3.3 - 13;
    final rests = [
      Offset(middle - radius * 2.06, floor),
      Offset(middle, floor),
      Offset(middle + radius * 2.06, floor),
      Offset(middle - radius * 1.03, floor - radius * 1.8),
      Offset(middle + radius * 1.03, floor - radius * 1.8),
    ];
    final coins = <Coin>[];
    for (var index = 0; index < rests.length; index++) {
      final age = t - 0.15 - index * 0.24;
      if (age <= 0) continue;
      final rest = rests[index];
      final high = rest.dy + radius * 1.4;
      final gone = math.max(0.0, t - _leaves - index * 0.06);
      final y = rest.dy - height(age, high) + gone * gone * 900;
      coins.add(
        Coin(
          center: Offset(rest.dx, y),
          radius: radius,
          pitch: 0.16,
          front: _faces[index],
          turn: _tilts[index] + (index.isEven ? 1 : -1) * 2.2 * math.exp(-age * 4.2),
        ),
      );
    }
    return coins;
  }

  /// How far above its resting place a dropped coin is: one fall, then two bounces that each keep a little less.
  static double height(double age, double high) {
    const fall = 0.4;
    if (age < fall) return high * (1 - (age / fall) * (age / fall));
    var left = age - fall, keep = 0.34;
    for (var i = 0; i < 2; i++) {
      final half = fall * keep;
      if (left < half * 2) {
        final q = left / half - 1;
        return high * keep * keep * (1 - q * q);
      }
      left -= half * 2;
      keep *= 0.34;
    }
    return 0;
  }
}

/// Three stacks, each taller than the one before, built coin by coin. The last coin stands up and turns.
class CoinStacks {
  const CoinStacks({required this.size, required this.radius, this.floor});

  static const lasts = 7.4;
  static const _heights = [2, 5, 8];
  static const _every = 0.16;
  static const _falls = 0.3;
  static const _leaves = 6.7;
  static const _count = 15;
  static const _built = 0.2 + _count * _every + _falls;

  final Size size;
  final double radius;
  final double? floor;

  List<Coin> coins(double time) {
    final t = time % lasts;
    final step = Coin.stepFor(radius);
    final floor = this.floor ?? size.height - radius * 0.55 - 15;
    final coins = <Coin>[];
    var order = 0;
    for (var column = 0; column < _heights.length; column++) {
      final x = size.width - radius * 1.25 - 8 - (_heights.length - 1 - column) * radius * 2.14;
      for (var level = 0; level < _heights[column]; level++) {
        final q = (t - 0.2 - order * _every) / _falls;
        order += 1;
        if (q <= 0) continue;
        final drop = q < 1 ? (1 - q * q) * radius * 2 : 0.0;
        final gone = CoinMath.smooth((t - _leaves) / 0.5);
        final coin = Coin(
          center: Offset(x, floor - level * step - drop),
          radius: radius,
          pitch: Coin.lying,
          front: usdc,
          opacity: math.min(1, q * 2) * (1 - gone),
        );
        if (order == _count) {
          final tip = CoinMath.smooth((t - _built) / 0.45);
          coin
            ..pitch = CoinMath.mix(Coin.lying, 0.12, tip)
            ..center = coin.center.translate(0, -tip * radius * 0.75)
            ..yaw = t > _built ? Coin.spin(t - _built) : 0
            ..back = usdc;
        }
        coins.add(coin);
      }
    }
    return coins;
  }
}

/// One coin rolling in from the left, turning over where it stops, and rolling on.
class CoinStroll {
  const CoinStroll({required this.size, required this.radius, required this.floor});

  static const lasts = 6.0;

  final Size size;
  final double radius;
  final double floor;

  Coin coin(double time) {
    final t = time % lasts;
    final middle = size.width / 2, off = middle + radius * 1.5;
    final comes = math.min(t / 1.9, 1.0), goes = ((t - 4.1) / 1.9).clamp(0.0, 1.0);
    final rock = comes >= 1 && goes == 0 ? 5 * math.sin((t - 1.9) * 5.5) * math.exp(-(t - 1.9) * 2.6) : 0.0;
    final x = middle - off * math.pow(1 - comes, 2) + off * goes * goes + rock;
    final flip = ((t - 2.75) / 0.75).clamp(0.0, 1.0);
    return Coin(
      center: Offset(x, floor - radius - math.sin(flip * math.pi) * radius * 0.9),
      radius: radius,
      pitch: 0.16,
      front: usdc,
      back: naira,
      turn: (x - middle) / radius,
      yaw: math.pi * CoinMath.smooth(flip),
    );
  }
}

/// Paints a list of coins back to front.
void paintCoins(Canvas canvas, Iterable<Coin> coins) {
  for (final coin in coins) {
    coin.paint(canvas);
  }
}
