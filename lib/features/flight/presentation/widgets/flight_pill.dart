import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/coins/coin.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/pressable.dart';
import '../../domain/flight_trip.dart';
import '../cubit/flight_cubit.dart';

/// Money on its way, out or in, at the top of Home where it can't be missed: a coin spinning between dollars and the
/// other money while it says Sending. When the money has really landed a tick takes the coin's place and it says Sent.
/// It stays six seconds while Home is open, then goes. Matches the iPhone's FlightPill.
class FlightPill extends StatefulWidget {
  const FlightPill({super.key, this.hidesAmount = false, required this.onTap});

  static const coin = 20.0;

  final bool hidesAmount;
  final VoidCallback onTap;

  @override
  State<FlightPill> createState() => _FlightPillState();
}

class _FlightPillState extends State<FlightPill> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker((_) => _now.value = DateTime.now());
  late final _now = ValueNotifier(DateTime.now());
  Timer? _leaving;

  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  @override
  void dispose() {
    _leaving?.cancel();
    _ticker.dispose();
    _now.dispose();
    super.dispose();
  }

  void _settled(FlightState state) {
    if (state.outcome == FlightOutcome.moving) return;
    _ticker.stop();
    HapticFeedback.lightImpact();
    if (state.outcome != FlightOutcome.sent) return;
    _leaving?.cancel();
    _leaving = Timer(FlightCubit.staysFor, () {
      if (mounted) context.read<FlightCubit>().dismiss();
    });
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<FlightCubit, FlightState>(
    listenWhen: (old, now) => old.outcome != now.outcome,
    listener: (_, state) => _settled(state),
    builder: (context, state) {
      final trip = state.trip;
      if (trip == null) return const SizedBox.shrink();
      final title = state.title(hidesAmount: widget.hidesAmount);
      final c = context.colors;
      return Semantics(
        button: true,
        label: title,
        hint: 'Shows the details',
        child: Pressable(
          scale: 0.96,
          onTap: widget.onTap,
          child: Container(
            height: 42,
            padding: const EdgeInsets.only(left: 7, right: 15),
            decoration: ShapeDecoration(
              color: c.surfaceRaised,
              shape: StadiumBorder(side: BorderSide(color: c.wash(0.08))),
              shadows: [BoxShadow(color: Colors.black.withValues(alpha: c.isDark ? 0.35 : 0.08), blurRadius: 14)],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox.square(dimension: 28, child: _mark(context, state, trip)),
                const SizedBox(width: 9),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: Text(
                    title,
                    key: ValueKey(title),
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: c.textPrimary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );

  Widget _mark(BuildContext context, FlightState state, FlightTrip trip) {
    final c = context.colors;
    if (state.outcome != FlightOutcome.moving) {
      final good = state.outcome == FlightOutcome.sent;
      return TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.3, end: 1),
        duration: const Duration(milliseconds: 450),
        curve: Curves.elasticOut,
        builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
        child: Center(
          child: Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(color: good ? c.confirmed : c.warning, shape: BoxShape.circle),
            child: FliqIcon(
              switch (state.outcome) {
                FlightOutcome.returned => 'arrow.uturn.backward',
                FlightOutcome.failed => 'exclamationmark',
                _ => 'checkmark',
              },
              size: 14,
              color: Colors.white,
            ),
          ),
        ),
      );
    }
    final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return ValueListenableBuilder(
      valueListenable: _now,
      builder: (_, now, _) {
        final seconds = reduced || state.spinsFrom == null
            ? 0.0
            : now.difference(state.spinsFrom!).inMicroseconds / 1e6;
        return CustomPaint(
          painter: _SpinPainter(
            seconds: seconds,
            ring: c.wash(0.14),
            arc: c.wash(0.9),
            coin: state.stage == FlightStage.home ? trip.coin : null,
          ),
        );
      },
    );
  }
}

/// A ring with a turning arc, and the coin spinning inside it between dollars and the other money.
class _SpinPainter extends CustomPainter {
  _SpinPainter({required this.seconds, required this.ring, required this.arc, this.coin});

  final double seconds;
  final Color ring;
  final Color arc;
  final CoinFace? coin;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 0.8;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, stroke..color = ring);
    final start = seconds / 1.3 * 2 * math.pi - math.pi / 2;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      start,
      0.3 * 2 * math.pi,
      false,
      stroke..color = arc,
    );
    if (coin case final face?) {
      Coin(center: center, radius: FlightPill.coin / 2, yaw: Coin.spin(seconds), front: face, back: usdc).paint(canvas);
    }
  }

  @override
  bool shouldRepaint(_SpinPainter old) => old.seconds != seconds || old.coin != coin || old.arc != arc;
}
