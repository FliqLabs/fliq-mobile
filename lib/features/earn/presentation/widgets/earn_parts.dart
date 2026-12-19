import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/coins/coin_scene.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../domain/entities/earn_overview.dart';

const _tabular = [FontFeature.tabularFigures()];

/// A simple mark for each lender, in its own colours, so the list reads at a glance.
class EarnProductLogo extends StatelessWidget {
  const EarnProductLogo({super.key, required this.id, required this.size});

  final String id;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: switch (id) {
        'kamino' => DecoratedBox(
          decoration: BoxDecoration(color: const Color(0xFF13244A), borderRadius: BorderRadius.circular(size * 0.28)),
          child: Center(
            child: Text(
              'k',
              style: TextStyle(
                fontSize: size * 0.56,
                fontWeight: FontWeight.w900,
                color: const Color(0xFFC9E7FF),
                height: 1,
              ),
            ),
          ),
        ),
        'jupiter' => CustomPaint(painter: _JupiterMark()),
        _ => DecoratedBox(
          decoration: BoxDecoration(shape: BoxShape.circle, color: context.colors.surfaceRaised),
        ),
      },
    ),
  );
}

class _JupiterMark extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2;
    canvas.drawCircle(center, radius, Paint()..color = const Color(0xFF10151C));
    final ring = radius - size.width * 0.14 - size.width * 0.07;
    canvas.drawCircle(
      center,
      ring,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.14
        ..shader = const SweepGradient(colors: [Color(0xFFC7F284), Color(0xFF00BEF0), Color(0xFFC7F284)])
            .createShader(Rect.fromCircle(center: center, radius: ring)),
    );
  }

  @override
  bool shouldRepaint(_JupiterMark old) => false;
}

/// "8.38% a year" with three bars that breathe, so the rate reads as alive.
class EarnRatePill extends StatefulWidget {
  const EarnRatePill({super.key, required this.apy});

  final String apy;

  @override
  State<EarnRatePill> createState() => _EarnRatePillState();
}

class _EarnRatePillState extends State<EarnRatePill> with SingleTickerProviderStateMixin {
  late final _wave = AnimationController(vsync: this, duration: const Duration(seconds: 2));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still) {
      _wave.stop();
    } else if (!_wave.isAnimating) {
      _wave.repeat();
    }
  }

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final green = context.colors.confirmed;
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: ShapeDecoration(color: green.withValues(alpha: 0.14), shape: const StadiumBorder()),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 11,
            child: AnimatedBuilder(
              animation: _wave,
              builder: (context, _) {
                final t = _wave.value * 2 * math.pi;
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < 3; i++) ...[
                      if (i > 0) const SizedBox(width: 1.5),
                      Container(
                        width: 2.5,
                        height: 11 * ([0.45, 0.7, 1.0][i] + 0.18 * math.sin(t + i * 0.9)).clamp(0.3, 1.0),
                        decoration: ShapeDecoration(color: green, shape: const StadiumBorder()),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '${EarnRate.percent(widget.apy)} a year',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: green, fontFeatures: _tabular),
          ),
        ],
      ),
    );
  }
}

/// The Earn balance, live: between loads it climbs by the second at today's rate, the way a savings ticker does.
class EarnLiveBalance extends StatefulWidget {
  const EarnLiveBalance({super.key, required this.cents, required this.apy, required this.since, this.hidden = false});

  static const hiddenText = '••••';

  final int cents;
  final double apy;
  final DateTime since;
  final bool hidden;

  /// Enough decimals that the last one moves about once a second; a small balance just shows cents.
  static int fraction(int cents, double apy) {
    final perSecond = cents / 100 * apy / 31536000;
    if (perSecond <= 0) return 2;
    final needed = (-math.log(perSecond) / math.ln10).ceil();
    return needed > 7 ? 2 : needed.clamp(4, 6);
  }

  @override
  State<EarnLiveBalance> createState() => _EarnLiveBalanceState();
}

class _EarnLiveBalanceState extends State<EarnLiveBalance> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker((_) => _now.value = DateTime.now());
  late final _now = ValueNotifier(DateTime.now());

  bool get _climbs =>
      widget.cents > 0 && widget.apy > 0 && !widget.hidden && !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(EarnLiveBalance old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (_climbs && !_ticker.isActive) _ticker.start();
    if (!_climbs && _ticker.isActive) _ticker.stop();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _now.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (widget.hidden) {
      return Text(
        EarnLiveBalance.hiddenText,
        style: TextStyle(fontSize: 64, fontWeight: FontWeight.w600, color: c.textPrimary),
      );
    }
    return ValueListenableBuilder(
      valueListenable: _now,
      builder: (context, now, _) {
        final start = widget.cents / 100;
        final climbs = _climbs;
        final fraction = climbs ? EarnLiveBalance.fraction(widget.cents, widget.apy) : 2;
        final years = math.max(0, now.difference(widget.since).inMilliseconds / 1000) / 31536000;
        final value = climbs ? start * math.pow(1 + widget.apy, years) : start;
        final text = NumberFormat.decimalPatternDigits(locale: 'en_US', decimalDigits: fraction).format(value);
        final cut = text.length - (fraction - 2);
        return FittedBox(
          fit: BoxFit.scaleDown,
          child: Text.rich(
            TextSpan(
              text: '\$${text.substring(0, cut)}',
              children: [
                TextSpan(
                  text: text.substring(cut),
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w500, color: c.textTertiary),
                ),
              ],
            ),
            maxLines: 1,
            style: TextStyle(
              fontSize: 64,
              fontWeight: FontWeight.w600,
              letterSpacing: -1.5,
              color: c.textPrimary,
              fontFeatures: _tabular,
            ),
          ),
        );
      },
    );
  }
}

/// Digits that roll into place like a meter, one after another.
class EarnOdometer extends StatefulWidget {
  const EarnOdometer({super.key, required this.text, required this.size});

  final String text;
  final double size;

  @override
  State<EarnOdometer> createState() => _EarnOdometerState();
}

class _EarnOdometerState extends State<EarnOdometer> {
  var _rolled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? setState(() => _rolled = true) : null);
  }

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: widget.size,
      fontWeight: FontWeight.w600,
      color: context.colors.textPrimary,
      fontFeatures: _tabular,
      height: 1.25,
    );
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Semantics(
      label: widget.text,
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (index, char) in widget.text.split('').indexed)
              if (int.tryParse(char) case final digit?)
                _Wheel(
                  digit: _rolled || still ? digit : 0,
                  style: style,
                  delay: Duration(milliseconds: index * 80),
                )
              else
                Text(char, style: style),
          ],
        ),
      ),
    );
  }
}

class _Wheel extends StatelessWidget {
  const _Wheel({required this.digit, required this.style, required this.delay});

  final int digit;
  final TextStyle style;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    final height = style.fontSize! * 1.25;
    return ClipRect(
      child: Stack(
        children: [
          // The widest digit sizes the wheel; the column of digits rolls inside it.
          Opacity(opacity: 0, child: Text('0', style: style)),
          Positioned.fill(
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: digit.toDouble()),
              duration: const Duration(milliseconds: 800) + delay,
              curve: Interval(delay.inMilliseconds / (800 + delay.inMilliseconds), 1, curve: Curves.easeOutBack),
              builder: (context, value, _) => OverflowBox(
                alignment: Alignment.topCenter,
                maxHeight: height * 10,
                child: Transform.translate(
                  offset: Offset(0, -value * height),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var d = 0; d < 10; d++)
                        SizedBox(
                          height: height,
                          child: Text('$d', style: style),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class EarnRise extends StatelessWidget {
  const EarnRise({super.key, required this.order, required this.child});

  final int order;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final delay = order * 60;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 550 + delay),
      curve: Interval(delay / (550 + delay), 1, curve: Curves.easeOutCubic),
      child: child,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 14 * (1 - t)), child: child),
      ),
    );
  }
}

/// A grey block in the shape of what is coming.
class EarnPlaceholder extends StatelessWidget {
  const EarnPlaceholder({super.key, this.width, required this.height, this.radius = 12});

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: width ?? double.infinity,
    height: height,
    decoration: BoxDecoration(color: context.colors.surfaceRaised, borderRadius: BorderRadius.circular(radius)),
  );
}

/// Earn for an account it isn't open to. It says only that, with no rates to tempt anyone.
class EarnNotOpen extends StatelessWidget {
  const EarnNotOpen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 120, 24, 0),
      child: Column(
        children: [
          SizedBox(
            width: 194,
            height: 150,
            child: CoinScene(
              still: 4,
              draw: (canvas, size, t) => paintCoins(canvas, CoinStacks(size: size, radius: 26).coins(t)),
            ),
          ),
          const SizedBox(height: 28),
          Text(
            "Earn isn't open for your account yet",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: c.textPrimary),
          ),
          const SizedBox(height: 8),
          Text(
            'Your dollars stay in your balance, ready to send anytime.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// Plain words on what happens to the dollars.
class EarnHowItWorks extends StatelessWidget {
  const EarnHowItWorks({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: context.colors.sheet,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
    builder: (_) => const EarnHowItWorks(),
  );

  static const points = [
    (
      'arrow.down.circle',
      'You choose where',
      'Your dollars are lent on Kamino or Jupiter Lend, the largest lending markets on Solana. '
          'Borrowers pay interest, and it comes to you.',
    ),
    (
      'chart.line.uptrend.xyaxis',
      'Interest every second',
      'Your Earn balance grows all the time. The rate moves with how much people borrow, so it changes during the day.',
    ),
    (
      'arrow.uturn.backward',
      'Take it out anytime',
      'Withdraw whenever you like. It lands back in your balance in seconds, and the network fees are on fliq.',
    ),
    (
      'checkmark.shield',
      'What to know',
      'Returns are not guaranteed. Lending protocols are audited, but they are software and carry risk. '
          "Only put in what you're happy to lend.",
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'How Earn works',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: c.textPrimary),
          ),
          for (final (icon, title, text) in points)
            Padding(
              padding: const EdgeInsets.only(top: 20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 28, child: FliqIcon(icon, size: 22, color: c.textPrimary)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: c.textPrimary),
                        ),
                        const SizedBox(height: 4),
                        Text(text, style: TextStyle(fontSize: 15, color: c.textSecondary)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
