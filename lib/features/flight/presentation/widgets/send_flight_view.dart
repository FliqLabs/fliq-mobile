import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/coins/coin.dart';
import '../../../../core/widgets/coins/coin_dance.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/institution_logo.dart';
import '../../domain/flight_trip.dart';
import '../cubit/flight_cubit.dart';
import 'flight_pill.dart';

/// Lays the send animation over every screen while it plays, so leaving one never stops it.
class FlightLayer extends StatelessWidget {
  const FlightLayer({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      child,
      BlocBuilder<FlightCubit, FlightState>(
        buildWhen: (old, now) => old.isCovering != now.isCovering || old.trip?.id != now.trip?.id,
        builder: (context, state) => state.isCovering && state.trip != null
            ? Positioned.fill(
                child: SendFlightView(key: ValueKey(state.trip!.id), trip: state.trip!),
              )
            : const SizedBox.shrink(),
      ),
    ],
  );
}

/// Money leaving, as on the iPhone: the person's dollars cross over coin by coin, drop into the bank, and the last coin
/// carries on up to the pill at the top of Home. It covers the app while the send is handed over, so there is no
/// spinner to wait on. A tap goes straight to Home.
class SendFlightView extends StatefulWidget {
  const SendFlightView({super.key, required this.trip});

  final FlightTrip trip;

  @override
  State<SendFlightView> createState() => _SendFlightViewState();
}

class _SendFlightViewState extends State<SendFlightView> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker((_) => _now.value = DateTime.now());
  late final _now = ValueNotifier(DateTime.now());
  var _landed = 0;
  var _dropped = 0;

  static const _from = usdc;

  @override
  void initState() {
    super.initState();
    _ticker.start();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<FlightCubit>().opened(widget.trip.id);
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    _now.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<FlightCubit>();
    final padding = MediaQuery.paddingOf(context);
    // Above the app's navigator, so it brings its own text style.
    return Material(
      type: MaterialType.transparency,
      child: Semantics(
        label: 'Sending ${widget.trip.amount} to ${widget.trip.to}',
        button: true,
        // Modal: screen readers stay here, not on the screens underneath.
        scopesRoute: true,
        explicitChildNodes: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: cubit.skip,
          child: ExcludeSemantics(
            child: LayoutBuilder(
              builder: (context, box) => ValueListenableBuilder(
                valueListenable: _now,
                builder: (context, now, _) => _scene(context, cubit.state, now, box.biggest, padding),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _scene(BuildContext context, FlightState state, DateTime now, Size size, EdgeInsets padding) {
    final c = context.colors;
    final dance = CoinDance(size: size, bottom: padding.bottom);
    final t = state.startedAt == null ? 0.0 : now.difference(state.startedAt!).inMicroseconds / 1e6;
    final q = state.leavesAt == null ? 0.0 : now.difference(state.leavesAt!).inMicroseconds / 1e6 / CoinDance.leaving;
    final gone = CoinDance.smooth(q / 0.6);
    final cardIn = CoinDance.smooth((t - CoinDance.gathers - 0.2) / 0.36);
    final landed = CoinDance.landed(t);
    final dropped = CoinDance.dropped(t);
    if (landed > _landed) HapticFeedback.lightImpact();
    if (dropped > _dropped) HapticFeedback.selectionClick();
    _landed = landed;
    _dropped = dropped;
    final card = dance.card;
    final captionY = CoinDance.mix(
      size.height * 0.585,
      card.bottom + 34,
      CoinDance.smooth((t - CoinDance.gathers) / 0.32),
    );
    final pill = Rect.fromLTWH(size.width / 2 - 80, padding.top + 24, FlightPill.coin, FlightPill.coin);

    return Stack(
      children: [
        Positioned.fill(
          child: ColoredBox(color: c.canvas.withValues(alpha: 1 - gone)),
        ),
        Positioned.fill(
          child: Opacity(
            opacity: 1 - gone,
            child: CustomPaint(painter: _GlowPainter(dance, t, ring: c.wash(0.28))),
          ),
        ),
        // Behind the card, so the coins drop in.
        if (state.leavesAt == null)
          Positioned.fill(
            child: CustomPaint(
              painter: _CoinsPainter(dance.coins(t, from: _from, to: widget.trip.coin)),
            ),
          ),
        if (widget.trip.place case final place?)
          Positioned(
            left: card.left,
            top: card.top + CoinDance.nudge(t) + 26 * (1 - cardIn) + 30 * gone,
            width: card.width,
            height: card.height,
            child: Opacity(
              opacity: (cardIn * (1 - gone)).clamp(0.0, 1.0),
              child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.001)
                  ..rotateX(6 * math.pi / 180 * (1 - cardIn))
                  ..scaleByDouble(0.94 + 0.06 * cardIn - 0.05 * gone, 0.94 + 0.06 * cardIn - 0.05 * gone, 1, 1),
                child: _FlightCard(place: place),
              ),
            ),
          ),
        Positioned(
          left: 0,
          right: 0,
          top: captionY,
          child: Opacity(
            opacity: (CoinDance.smooth((t - 0.3) / 0.3) * (1 - gone)).clamp(0.0, 1.0),
            child: _Caption(trip: widget.trip, left: CoinDance.count - CoinDance.lifted(t), landed: landed),
          ),
        ),
        if (state.leavesAt != null)
          Positioned.fill(
            child: CustomPaint(
              painter: _CoinsPainter([
                dance.leavingCoin(
                  math.min(q, 1),
                  spinning: state.spinsFrom == null ? 0 : now.difference(state.spinsFrom!).inMicroseconds / 1e6,
                  pill: pill,
                  from: _from,
                  to: widget.trip.coin,
                ),
              ]),
            ),
          ),
      ],
    );
  }
}

class _CoinsPainter extends CustomPainter {
  _CoinsPainter(this.coins);

  final List<Coin> coins;

  @override
  void paint(Canvas canvas, Size size) {
    for (final coin in coins) {
      coin.paint(canvas);
    }
  }

  @override
  bool shouldRepaint(_CoinsPainter old) => true;
}

/// Blue light around the dollars that fades as they leave, and a faint ring where the first one will land.
class _GlowPainter extends CustomPainter {
  _GlowPainter(this.dance, this.t, {required this.ring});

  final CoinDance dance;
  final double t;
  final Color ring;

  @override
  void paint(Canvas canvas, Size size) {
    final left = (CoinDance.count - CoinDance.lifted(t)) / CoinDance.count;
    final shown = CoinDance.smooth((t - 0.35) / 0.5);
    final reach = dance.radius * 4.6;
    final glow = Offset(dance.left.dx, dance.left.dy - dance.radius * 0.6);
    if (shown * left > 0) {
      canvas.drawCircle(
        glow,
        reach,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFF3B7BFF).withValues(alpha: 0.42 * shown * left),
              const Color(0xFF3B7BFF).withValues(alpha: 0.12 * shown * left),
              const Color(0x003B7BFF),
            ],
          ).createShader(Rect.fromCircle(center: glow, radius: reach)),
      );
    }
    final ringShown =
        CoinDance.smooth((t - 0.6) / 0.3) * (1 - CoinDance.smooth((t - CoinDance.hopStart(0) - 0.6) / 0.25));
    if (ringShown > 0) {
      canvas.drawOval(
        Rect.fromCenter(center: dance.right, width: dance.radius * 2, height: dance.radius * 1.1),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = ring.withValues(alpha: ring.a * ringShown),
      );
    }
  }

  @override
  bool shouldRepaint(_GlowPainter old) => old.t != t;
}

/// "Sending to Dara Okonkwo", and the two amounts rolling as each coin leaves and lands.
class _Caption extends StatelessWidget {
  const _Caption({required this.trip, required this.left, required this.landed});

  final FlightTrip trip;
  final int left;
  final int landed;

  static String _share(double whole, int coins, int decimals) {
    final value = coins == CoinDance.count ? whole : whole * coins / CoinDance.count;
    return NumberFormat.currency(locale: 'en_US', symbol: '', decimalDigits: decimals).format(value);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final figures = TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w500,
      color: c.textSecondary,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          Text(
            'Sending to ${trip.to}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w600, color: c.textPrimary),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('\$${_share(trip.dollars, left, 2)}', style: figures),
              const SizedBox(width: 8),
              FliqIcon('arrow.right', size: 13, color: c.textTertiary),
              const SizedBox(width: 8),
              Text(
                '${trip.symbol}${_share(trip.arriving, landed, trip.decimals)}',
                style: figures.copyWith(color: c.textPrimary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The account the money is going to, in its bank's own colour.
class _FlightCard extends StatelessWidget {
  const _FlightCard({required this.place});

  final FlightPlace place;

  /// The colour each bank is known by, as the iPhone reads it from the logo. Grey for the rest.
  static const _tints = {
    'gtbank': Color(0xFFE05A14),
    'opay': Color(0xFF1DBF8E),
    'kuda': Color(0xFF40196D),
    'moniepoint': Color(0xFF0357EE),
    'access-bank': Color(0xFFEF7D00),
    'uba': Color(0xFFD42E12),
    'zenith-bank': Color(0xFFE30613),
    'first-bank': Color(0xFF003B65),
    'palmpay': Color(0xFF6E3BE4),
    'fidelity-bank': Color(0xFF1B2A6B),
    'sterling-bank': Color(0xFFD71E28),
    'stanbic-ibtc': Color(0xFF0033A1),
    'fcmb': Color(0xFF5C2D91),
    'wema-bank': Color(0xFF8B1D6E),
    'ecobank': Color(0xFF005B82),
    'mpesa': Color(0xFF3AA935),
  };

  @override
  Widget build(BuildContext context) {
    final tint = _tints[place.logoKey] ?? const Color(0xFF2A2A2E);
    final radius = BorderRadius.circular(24);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: radius,
        color: const Color(0xFF141416),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.5), blurRadius: 24, offset: const Offset(0, 14))],
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(const Color(0xFF141416), tint, 0.85)!, Color.lerp(const Color(0xFF141416), tint, 0.45)!],
        ),
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0, 0.4, 1],
          colors: [Colors.white.withValues(alpha: 0.16), Colors.transparent, Colors.black.withValues(alpha: 0.28)],
        ),
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: Colors.white),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                InstitutionLogo(name: place.name, logoKey: place.logoKey, size: 34),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    place.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              place.holder,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 3),
            Text(
              place.detail,
              style: TextStyle(
                fontSize: 14,
                color: Colors.white.withValues(alpha: 0.7),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
