import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import 'fliq_icon.dart';

/// The moment money lands: the coin with where it went as its badge, a burst of specks, the amount counting up to its
/// value, then the details sharpening in. Matches the iPhone's SentCelebration.
class SentCelebration extends StatefulWidget {
  const SentCelebration({
    super.key,
    required this.cents,
    this.symbol = r'$',
    this.caption,
    this.badge,
    this.details,
    this.animated = true,
  });

  final int cents;
  final String symbol;
  final String? caption;

  /// What the coin is wearing: a flag for a bank, a network logo for a wallet. A green tick when null.
  final Widget? badge;
  final Widget? details;
  final bool animated;

  @override
  State<SentCelebration> createState() => _SentCelebrationState();
}

class _SentCelebrationState extends State<SentCelebration> with TickerProviderStateMixin {
  late final _play = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
  late final Ticker _burstTicker = createTicker((elapsed) {
    _burst.value = elapsed.inMicroseconds / 1e6;
    if (_burst.value > 1.5) _burstTicker.stop();
  });
  final _burst = ValueNotifier(0.0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final still = !widget.animated || (MediaQuery.maybeDisableAnimationsOf(context) ?? false);
      if (still) {
        _play.value = 1;
        return;
      }
      HapticFeedback.mediumImpact();
      _play.forward();
      _burstTicker.start();
    });
  }

  @override
  void dispose() {
    _burstTicker.dispose();
    _burst.dispose();
    _play.dispose();
    super.dispose();
  }

  static String _format(String symbol, double cents) {
    final whole = cents ~/ 100;
    final rest = (cents.round() % 100).toString().padLeft(2, '0');
    final grouped = whole.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
    return '$symbol$grouped.$rest';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AnimatedBuilder(
      animation: _play,
      builder: (context, _) {
        final t = _play.value;
        final coinIn = Curves.elasticOut.transform((t / 0.4).clamp(0.0, 1.0));
        final counted = 1 - math.pow(1 - (t / 0.6).clamp(0.0, 1.0), 3).toDouble();
        final revealed = Curves.easeOut.transform(((t - 0.55) / 0.45).clamp(0.0, 1.0));
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 120,
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: -120,
                    right: -120,
                    top: -90,
                    bottom: -90,
                    child: IgnorePointer(child: CustomPaint(painter: _Burst(_burst, c))),
                  ),
                  Opacity(
                    opacity: coinIn.clamp(0.0, 1.0),
                    child: Transform.scale(scale: 0.4 + 0.6 * coinIn, child: _coin(c)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              _format(widget.symbol, widget.cents * counted),
              style: TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.w700,
                letterSpacing: -1,
                color: c.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            if (widget.caption != null) ...[
              const SizedBox(height: 14),
              Opacity(
                opacity: revealed,
                child: Text(
                  widget.caption!,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: c.textSecondary),
                ),
              ),
            ],
            if (widget.details != null) ...[
              const SizedBox(height: 14),
              Opacity(
                opacity: revealed,
                child: Transform.scale(scale: 0.96 + 0.04 * revealed, child: widget.details),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _coin(FliqColors c) => SizedBox(
    width: 84,
    height: 84,
    child: Stack(
      children: [
        Image.asset('assets/logos/tokens/usdc.png', width: 78, height: 78),
        Positioned(
          right: 0,
          bottom: 0,
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.badge == null ? c.confirmed : null,
              border: Border.all(color: c.canvas, width: 3),
            ),
            clipBehavior: Clip.antiAlias,
            alignment: Alignment.center,
            child: widget.badge ?? const FliqIcon('checkmark', size: 16, color: Colors.black),
          ),
        ),
      ],
    ),
  );
}

/// Specks that fly out of the coin and fade. The same specks every time, so the burst looks designed.
class _Burst extends CustomPainter {
  _Burst(this.time, this.colors) : super(repaint: time);

  final ValueNotifier<double> time;
  final FliqColors colors;

  static final _pieces = List.generate(90, _Piece.new);

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    if (t <= 0) return;
    final center = size.center(Offset.zero);
    final palette = [
      colors.textPrimary,
      colors.confirmed,
      const Color(0xFF2775CA),
      const Color(0xFF8FB4FF),
      const Color(0xFF32D74B),
    ];
    for (final piece in _pieces) {
      final life = t / piece.life;
      if (life >= 1) continue;
      final travel = piece.speed * (1 - math.pow(1 - life, 3));
      final point = Offset(
        center.dx + math.cos(piece.angle) * travel,
        center.dy + math.sin(piece.angle) * travel + 40 * life * life,
      );
      canvas
        ..save()
        ..translate(point.dx, point.dy)
        ..rotate(piece.spin * t);
      final rect = Rect.fromCenter(center: Offset.zero, width: piece.length, height: piece.width);
      canvas
        ..drawRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(piece.width / 2)),
          Paint()..color = palette[piece.color].withValues(alpha: 1 - life),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_Burst old) => old.colors != colors;
}

class _Piece {
  _Piece(int seed) {
    final random = math.Random(seed * 7919 + 1);
    angle = random.nextDouble() * 2 * math.pi;
    speed = 90 + random.nextDouble() * 120;
    life = 0.7 + random.nextDouble() * 0.6;
    spin = -8 + random.nextDouble() * 16;
    final dash = random.nextBool();
    length = dash ? 7 + random.nextDouble() * 6 : 4 + random.nextDouble() * 3;
    width = dash ? 3 : length;
    color = random.nextInt(5);
  }

  late final double angle;
  late final double speed;
  late final double life;
  late final double spin;
  late final double length;
  late final double width;
  late final int color;
}
