import 'dart:math' as math;

import 'package:flutter/painting.dart';

import 'coin.dart';

/// Where every coin is at each moment of the send animation, as on the iPhone: one coin lifts off and becomes a stack,
/// the stack crosses over coin by coin and changes money on the way, then drops into the bank. Times are seconds from
/// the moment the send was approved.
class CoinDance {
  const CoinDance({required this.size, this.bottom = 34});

  static const count = 6;

  static const _grows = 0.42;
  static const _hops = 0.98;
  static const _hopEvery = 0.3;
  static const _hopFor = 0.72;
  static const gathers = _hops + (count - 1) * _hopEvery + _hopFor + 0.08;
  static const _gatherFor = 0.46;
  static const drops = gathers + _gatherFor + 0.12;
  static const _dropEvery = 0.115;
  static const _dropFor = 0.4;

  /// From here only the last coin is left, spinning, and Home can show as soon as the send has been taken.
  static const ready = drops + (count - 1) * _dropEvery + 0.22;

  /// The flight of the last coin up to the pill.
  static const leaving = 0.86;

  final Size size;

  /// The bottom of the safe area: the first coin lifts off where the slide ended.
  final double bottom;

  double get radius => math.min(size.width * 0.088, 38);
  double get _offset => radius * 1.95;
  double get _step => Coin.stepFor(radius);
  Offset get left => Offset(size.width / 2 - _offset, size.height * 0.5);
  Offset get right => Offset(size.width / 2 + _offset, size.height * 0.5);
  Offset get _slide => Offset(size.width - 46, size.height - bottom - 42);

  Rect get card {
    final width = math.min(size.width * 0.73, 330.0);
    return Rect.fromLTWH((size.width - width) / 2, size.height * 0.42, width, width * 0.6);
  }

  /// The stack over the card, and where the last coin waits.
  Offset get over => Offset(size.width / 2, card.top - radius * 1.75);

  static double hopStart(int coin) => _hops + coin * _hopEvery;
  static int lifted(double t) => [for (var c = 0; c < count; c++) c].where((c) => t >= hopStart(c)).length;
  static int landed(double t) => [for (var c = 0; c < count; c++) c].where((c) => t >= hopStart(c) + _hopFor).length;

  /// How many coins have gone into the card.
  static int dropped(double t) =>
      [for (var c = 0; c < count - 1; c++) c].where((c) => t >= drops + c * _dropEvery + _dropFor * 0.8).length;

  /// The card gives a little under each coin that drops in.
  static double nudge(double t) {
    var sum = 0.0;
    for (var coin = 0; coin < count - 1; coin++) {
      final age = t - (drops + coin * _dropEvery + _dropFor * 0.8);
      if (age > 0 && age < 0.5) sum += math.sin(age * 2 * math.pi / 0.34) * math.exp(-age * 9) * 4;
    }
    return sum;
  }

  /// Back to front. [to] is what the coins become.
  List<Coin> coins(double t, {required CoinFace from, required CoinFace to}) {
    if (t < 0) return const [];
    return [..._standing(t, from), ...(t < drops ? _crossing(t, from, to) : _dropping(t, from, to))];
  }

  List<Coin> _standing(double t, CoinFace from) {
    final arrive = smooth(t / _grows);
    final grown = 1 + (count - 1) * smooth((t - _grows) / 0.42);
    final remaining = count - lifted(t);
    if (remaining <= 0) return const [];
    if (t < _grows) {
      final up = math.sin(arrive * math.pi / 2);
      final at = Offset(mix(_slide.dx, left.dx, arrive), mix(_slide.dy, left.dy, up));
      return [
        _lying(at, from, pitch: mix(0, Coin.lying, arrive), scale: mix(0.7, 1, arrive), opacity: math.min(t / 0.12, 1)),
      ];
    }
    final top = math.min(grown - 1, (remaining - 1).toDouble());
    return [
      for (var level = 0; level <= top.ceil(); level++)
        _lying(Offset(left.dx, left.dy - math.min(level.toDouble(), top) * _step), from),
    ];
  }

  List<Coin> _crossing(double t, CoinFace from, CoinFace to) {
    final gather = smooth((t - gathers) / _gatherFor);
    final stack = <Coin>[], air = <Coin>[];
    for (var coin = 0; coin < count; coin++) {
      final q = (t - hopStart(coin)) / _hopFor;
      if (q < 0) continue;
      if (q >= 1) {
        final since = t - hopStart(coin) - _hopFor;
        final settle = since < 0.3 ? math.sin(since * math.pi / 0.15) * math.exp(-since * 14) * 2.5 : 0.0;
        final home = Offset(mix(right.dx, over.dx, gather), mix(right.dy, over.dy, gather));
        stack.add(_lying(Offset(home.dx, home.dy - coin * _step + settle), to));
      } else {
        air.add(_hopping(coin, q, from, to));
      }
    }
    return [...stack, ...air];
  }

  /// Up off the left stack, over, edge on at the top, and down on the right as the other money.
  Coin _hopping(int coin, double q, CoinFace from, CoinFace to) {
    final start = Offset(left.dx, left.dy - (count - 1 - coin) * _step);
    final end = Offset(right.dx, right.dy - coin * _step);
    final along = mix(q, smooth(q), 0.75);
    final peak = math.min(start.dy, end.dy) - radius * 1.9;
    final ground = mix(start.dy, end.dy, q);
    final middle = (start.dy + end.dy) / 2;
    final y = ground - (middle - peak) * 4 * q * (1 - q);
    final away = (2 * q - 1).abs();
    final open = away < 0.42 ? 0.8 * math.sin(away / 0.42 * math.pi / 2) : mix(0.8, 0.55, smooth((away - 0.42) / 0.58));
    final made = _lying(
      Offset(mix(start.dx, end.dx, along), y),
      q < 0.5 ? from : to,
      pitch: math.acos(open.clamp(0.0, 1.0)),
      scale: 1 + 0.1 * math.sin(q * math.pi),
    );
    made.roll = 0.15 * math.sin(q * 2 * math.pi) * (coin.isEven ? 1 : -1);
    // A coin seen edge on would look like a puck: it thins out there.
    made.thickness *= 0.4 + 0.6 * math.min(open / 0.55, 1);
    return made;
  }

  /// The bottom coin of the stack turns to face the viewer and falls in behind the card, again and again, until one is
  /// left. That one tips up and spins.
  List<Coin> _dropping(double t, CoinFace from, CoinFace to) {
    final falling = <Coin>[], stack = <Coin>[];
    for (var coin = 0; coin < count; coin++) {
      var below = 0.0;
      for (var under = 0; under < coin; under++) {
        below += smooth((t - drops - under * _dropEvery - 0.03) / 0.15);
      }
      final rest = Offset(over.dx, over.dy - (coin - below) * _step);
      final q = (t - drops - coin * _dropEvery) / _dropFor;
      if (coin == count - 1) {
        stack.add(_last(t, rest, from, to));
      } else if (q <= 0) {
        stack.add(_lying(rest, to));
      } else if (q < 1) {
        final fall = card.top + radius * 1.3 - rest.dy;
        final made = _lying(
          Offset(rest.dx, rest.dy + fall * (q * q * 0.75 + q * 0.25)),
          to,
          pitch: mix(Coin.lying, 0.1, smooth(q / 0.55)),
        );
        made.roll = 0.12 * math.sin(q * math.pi) * (coin.isEven ? 1 : -1);
        falling.add(made);
      }
    }
    return [...falling.reversed, ...stack];
  }

  Coin _last(double t, Offset at, CoinFace from, CoinFace to) {
    final tip = smooth((t - ready + 0.2) / 0.4);
    return _lying(at, to, pitch: mix(Coin.lying, 0.12, tip))
      ..back = from
      ..yaw = t > ready ? Coin.spin(t - ready) : 0;
  }

  /// The last coin on its way up to the pill: [q] from 0 to 1 over [leaving].
  Coin leavingCoin(
    double q, {
    required double spinning,
    required Rect pill,
    required CoinFace from,
    required CoinFace to,
  }) {
    final go = smooth((q - 0.08) / 0.92);
    return _lying(
        Offset(mix(over.dx, pill.center.dx, go * go), mix(over.dy, pill.center.dy, go)),
        to,
        pitch: 0.12 * (1 - go),
        scale: mix(1, pill.width / 2 / radius, go),
      )
      ..back = from
      ..yaw = Coin.spin(spinning);
  }

  Coin _lying(Offset at, CoinFace face, {double? pitch, double scale = 1, double opacity = 1}) {
    final r = radius * scale;
    return Coin(center: at, radius: r, pitch: pitch ?? Coin.lying, front: face, opacity: opacity);
  }

  static double smooth(double x) => CoinMath.smooth(x);
  static double mix(double a, double b, double t) => CoinMath.mix(a, b, t);
}
