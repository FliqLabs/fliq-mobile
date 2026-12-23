import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/format/fliq_handle.dart';
import '../../../../core/format/money.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/coins/coin.dart';
import '../../../../core/widgets/coins/coin_scene.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/person_avatar.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../activity/domain/entities/activity_item.dart';
import '../../../earn/domain/entities/earn_overview.dart';
import '../../../invite/domain/entities/referral.dart';
import '../../../plan/domain/entities/plan.dart';
import '../../../plan/presentation/widgets/plus_marks.dart';
import '../../domain/entities/month_summary.dart';

/// The cards Home can show, in the order they come.
enum HomeCard { verify, cashOut, getPaid, earn, invite, plus, month }

/// Between the buttons and Recent: one short card at a time, each with a title, a line and a small moving picture.
/// The whole card opens what it is about. It moves on by itself every six seconds; a swipe by hand restarts the wait.
/// The month's numbers hide and show with the balance. Matches the iPhone's HomeCards.
class HomeCards extends StatefulWidget {
  const HomeCards({
    super.key,
    required this.history,
    required this.hidesBalance,
    required this.onSend,
    required this.onGetPaid,
    this.fliqName,
    this.nairaPerDollar,
    this.now,
    this.earn,
    this.onEarn,
    this.plan,
    this.onPlus,
    this.referrals,
    this.onInvite,
    this.displayName,
    this.needsVerify = false,
    this.onVerify,
  });

  static const height = 104.0;
  static const dwell = Duration(seconds: 6);
  static const radius = 26.0;

  final List<ActivityItem> history;
  final bool hidesBalance;
  final String? fliqName;
  final double? nairaPerDollar;
  final VoidCallback onSend;
  final VoidCallback onGetPaid;
  final DateTime? now;

  /// Shown as a card once Earn is open to the account.
  final EarnOverview? earn;
  final VoidCallback? onEarn;

  /// Sells fliq Plus while the plan is enabled and the person is not on it.
  final PlanOverview? plan;
  final VoidCallback? onPlus;

  /// Sells inviting while referrals are on and the person has a link to share.
  final ReferralOverview? referrals;
  final VoidCallback? onInvite;

  /// The person's own name, for the invite card's first avatar.
  final String? displayName;

  /// The naira partner still needs the person's identity (`GET /kyc` says required).
  final bool needsVerify;
  final VoidCallback? onVerify;

  /// Which cards show: paying a bank always, getting paid once there is a name, Earn once it is open, inviting while
  /// referrals are on with a link, Plus while there is one to buy, and the month once there is something to sum up.
  static List<HomeCard> cardsFor({
    required List<ActivityItem> history,
    String? fliqName,
    EarnOverview? earn,
    PlanOverview? plan,
    ReferralOverview? referrals,
    bool needsVerify = false,
  }) => [
    if (needsVerify) HomeCard.verify,
    HomeCard.cashOut,
    if (fliqName != null) HomeCard.getPaid,
    if (earn?.enabled ?? false) HomeCard.earn,
    if (referrals != null && referrals.enabled && referrals.link != null) HomeCard.invite,
    if (plan != null && plan.enabled && !plan.isOn) HomeCard.plus,
    if (history.isNotEmpty) HomeCard.month,
  ];

  static (String, String) inviteWords(ReferralOverview referrals) =>
      ('Earn ${Points.label(referrals.inviterPoints)} per friend', 'Share your link, you both get points');

  static (String, String) plusWords(PlanOverview plan) => (
    'Get fliq Plus',
    '${plan.plus.coveredSends} covered sends and ${plan.plus.pointsMultiplier}× points for ${plan.price}',
  );

  /// "@ada": the handle only, never the account under the hood.
  static String display(String name) => '@${FliqHandle.of(name)}';

  static String rate(double perDollar) => '\$1 = ₦${NumberFormat('#,##0.00', 'en_US').format(perDollar)}';

  static const verifyWords = ('Verify to add naira', 'Level 1 of 2, about a minute');

  static (String, String) cashOutWords(double? perDollar) =>
      ('Pay any Nigerian bank', perDollar == null ? 'Just paste the account number' : '${rate(perDollar)} right now');

  static (String, String) getPaidWords(String name) => ('Get paid by name', 'Just share ${display(name)}');

  /// Before anything is in, the best rate on offer. After, what is earning and what it has made.
  static (String, String) earnWords(EarnOverview earn, {required bool hidden}) => (
    !earn.hasMoney
        ? 'Earn on your dollars'
        : hidden
        ? 'Earning'
        : '\$${Money.fromCents(earn.balanceCents)} earning',
    !earn.hasMoney
        ? 'Up to ${EarnRate.percent(earn.bestApy ?? '0')} a year'
        : hidden
        ? '${EarnRate.percent(earn.apy)} a year'
        : '+\$${Money.fromCents(earn.earnedCents)} at ${EarnRate.percent(earn.apy)} a year',
  );

  static final _dollars = NumberFormat('#,##0.00', 'en_US');

  static (String, String) monthWords(MonthSummary summary, DateTime now, {required bool hidden}) {
    final month = DateFormat.MMMM('en_US').format(now);
    final banked = summary.cashedOutNaira > 0
        ? ', ${Money.naira(summary.cashedOutNaira.toDouble())} of it to banks'
        : '';
    return (
      hidden ? 'Your $month' : '+\$${_dollars.format(summary.moneyIn)} in $month',
      hidden ? 'In and out, day by day' : '\$${_dollars.format(summary.moneyOut)} out$banked',
    );
  }

  @override
  State<HomeCards> createState() => _HomeCardsState();
}

class _HomeCardsState extends State<HomeCards> {
  final _pages = PageController();
  Timer? _timer;
  int _page = 0;

  List<HomeCard> get _cards => HomeCards.cardsFor(
    history: widget.history,
    fliqName: widget.fliqName,
    earn: widget.earn,
    plan: widget.plan,
    referrals: widget.referrals,
    needsVerify: widget.needsVerify,
  );

  @override
  void initState() {
    super.initState();
    _wait();
  }

  @override
  void didUpdateWidget(HomeCards old) {
    super.didUpdateWidget(old);
    // Cards come and go with the account, so the page shown must still be one of them.
    final count = _cards.length;
    if (_page >= count) {
      _page = 0;
      if (_pages.hasClients) _pages.jumpToPage(0);
    }
  }

  void _wait() {
    _timer?.cancel();
    _timer = Timer(HomeCards.dwell, () {
      if (!mounted || !_pages.hasClients || _cards.length < 2) return _wait();
      final next = (_page + 1) % _cards.length;
      _pages.animateToPage(next, duration: const Duration(milliseconds: 500), curve: Curves.easeInOut);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pages.dispose();
    super.dispose();
  }

  Widget _card(HomeCard card, bool shown) {
    final now = widget.now ?? DateTime.now();
    switch (card) {
      case HomeCard.verify:
        final (title, detail) = HomeCards.verifyWords;
        return _tappable(
          widget.onVerify,
          _FlatCard(
            title: title,
            detail: detail,
            art: const Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: EdgeInsets.only(right: 22),
                child: SizedBox.square(dimension: 60, child: LevelRing(progress: 0.08, icon: 'checkmark.shield')),
              ),
            ),
          ),
        );
      case HomeCard.cashOut:
        final (title, detail) = HomeCards.cashOutWords(widget.nairaPerDollar);
        return _tappable(
          widget.onSend,
          _FlatCard(
            title: title,
            detail: detail,
            art: CoinScene(isRunning: shown, still: 3.1, draw: _cashOutOn(context.colors.surface)),
          ),
        );
      case HomeCard.getPaid:
        final (title, detail) = HomeCards.getPaidWords(widget.fliqName!);
        return _tappable(
          widget.onGetPaid,
          _FlatCard(
            title: title,
            detail: detail,
            art: CoinScene(
              isRunning: shown,
              still: 3,
              draw: (canvas, size, t) => paintCoins(canvas, CoinHeap(size: size, radius: 18).coins(t)),
            ),
          ),
        );
      case HomeCard.earn:
        final (title, detail) = HomeCards.earnWords(widget.earn!, hidden: widget.hidesBalance);
        return _tappable(
          widget.onEarn,
          _FlatCard(
            title: title,
            detail: detail,
            art: CoinScene(
              isRunning: shown,
              still: 4,
              draw: (canvas, size, t) => paintCoins(canvas, CoinStacks(size: size, radius: 19).coins(t)),
            ),
          ),
        );
      case HomeCard.invite:
        final (title, detail) = HomeCards.inviteWords(widget.referrals!);
        return _tappable(
          widget.onInvite,
          _FlatCard(
            title: title,
            detail: detail,
            art: Padding(
              padding: const EdgeInsets.only(right: 22),
              child: _InviteArt(name: widget.displayName ?? widget.fliqName ?? 'you'),
            ),
          ),
        );
      case HomeCard.plus:
        final (title, detail) = HomeCards.plusWords(widget.plan!);
        return _tappable(
          widget.onPlus,
          _FlatCard(
            title: title,
            detail: detail,
            art: const Align(
              alignment: Alignment.centerRight,
              child: Padding(padding: EdgeInsets.only(right: 22), child: PlusMark.card()),
            ),
          ),
        );
      case HomeCard.month:
        final summary = MonthSummary.of(widget.history, now: widget.now);
        final (title, detail) = HomeCards.monthWords(summary, now, hidden: widget.hidesBalance);
        return _FlatCard(
          title: title,
          detail: detail,
          art: Padding(
            padding: const EdgeInsets.fromLTRB(0, 26, 20, 26),
            child: _MonthBars(summary: summary, muted: widget.hidesBalance),
          ),
        );
    }
  }

  Widget _tappable(VoidCallback? onTap, Widget card) => Semantics(
    button: true,
    child: Pressable(scale: 0.98, onTap: onTap, child: card),
  );

  @override
  Widget build(BuildContext context) {
    final cards = _cards;
    return Column(
      children: [
        SizedBox(
          height: HomeCards.height,
          child: PageView(
            controller: _pages,
            onPageChanged: (page) {
              setState(() => _page = page);
              _wait();
            },
            children: [
              for (final (index, card) in cards.indexed)
                Padding(
                  key: ValueKey(card),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _card(card, index == _page),
                ),
            ],
          ),
        ),
        if (cards.length > 1) ...[
          const SizedBox(height: 10),
          ExcludeSemantics(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var index = 0; index < cards.length; index++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: index == _page ? 16 : 6,
                    height: 6,
                    decoration: ShapeDecoration(
                      color: index == _page ? context.colors.textPrimary : context.colors.textTertiary,
                      shape: const StadiumBorder(),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// A flat card: what it is, one line about it, and a picture on the right that runs to the card's edges.
class _FlatCard extends StatelessWidget {
  const _FlatCard({required this.title, required this.detail, required this.art});

  final String title;
  final String detail;
  final Widget art;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(HomeCards.radius),
        border: Border.all(color: c.wash(0.06)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: c.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  detail,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    color: c.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(width: 158, child: art),
        ],
      ),
    );
  }
}

/// Dollars rolling toward a bank and turning into naira on the way. The bank changes as they arrive. [ground] is the
/// card's colour, for the ring that cuts the bank out of the coins behind it.
CoinDraw _cashOutOn(Color ground) =>
    (canvas, size, t) => _cashOut(canvas, size, t, ground);

void _cashOut(Canvas canvas, Size size, double t, Color ground) {
  const radius = 23.0;
  final bank = Offset(size.width - 43, size.height / 2);
  final crossing = CoinCrossing(
    from: usdc,
    to: naira,
    radius: 13,
    start: Offset(14, bank.dy),
    end: bank,
    fadesIn: true,
    turnsAt: 0.2,
  );
  paintCoins(canvas, crossing.coins(t).reversed);

  // Each coin that goes in nudges the bank, and every second one turns it over to the next.
  final (count, ago) = CoinCrossing.arrived(t);
  final swell = ago < 0.45 ? 1 + 0.08 * math.sin(ago / 0.45 * math.pi) : 1.0;
  final turns = count > 0 && count.isEven;
  final turn = turns ? CoinMath.smooth((ago - 0.25) / 0.5) : 1.0;
  final next = count ~/ 2;
  final index = turns && turn < 0.5 ? next - 1 : next;
  canvas
    ..save()
    ..translate(bank.dx, bank.dy)
    ..scale(swell * math.max(0.02, math.cos(turn * math.pi).abs()), swell);
  final disc = Rect.fromCircle(center: Offset.zero, radius: radius);
  canvas
    ..drawOval(disc.inflate(4), Paint()..color = ground)
    ..clipPath(Path()..addOval(disc))
    ..drawRect(disc, Paint()..color = const Color(0xFFFFFFFF));
  final logo = CoinImages.asset(CoinImages.banks[index % CoinImages.banks.length]);
  if (logo != null) {
    canvas.drawImageRect(
      logo,
      Rect.fromLTWH(0, 0, logo.width.toDouble(), logo.height.toDouble()),
      disc.inflate(2.5),
      Paint()..filterQuality = ui.FilterQuality.medium,
    );
  }
  canvas.restore();
}

/// One thin bar per day of the month, as tall as the running total of money in less money out by that day, so the
/// row traces how the month went. Today is bright; days still to come stay low and faint.
class _MonthBars extends StatelessWidget {
  const _MonthBars({required this.summary, required this.muted});

  static const barWidth = 3.5;

  final MonthSummary summary;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final levels = muted ? [for (final _ in summary.days) MonthSummary.floor] : summary.levels;
    final count = math.max(summary.daysInMonth, levels.length);
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, box) {
          // Thin enough that a 31-day month always fits, with room between the bars.
          final width = math.min(barWidth, box.maxWidth / count * 0.7);
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var index = 0; index < count; index++)
                Container(
                  width: width,
                  height: (box.maxHeight * (index < levels.length ? levels[index] : MonthSummary.floor)).clamp(
                    width,
                    box.maxHeight,
                  ),
                  decoration: ShapeDecoration(
                    color: _color(context, index, levels.length),
                    shape: const StadiumBorder(),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Color _color(BuildContext context, int index, int today) {
    final c = context.colors;
    if (index >= today) return c.wash(0.07);
    if (muted) return c.wash(0.16);
    return index == today - 1 ? c.textPrimary : c.wash(0.26);
  }
}

/// Two friends side by side, the second still an outline: the invite that has not been sent yet.
class _InviteArt extends StatelessWidget {
  const _InviteArt({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // The iPhone's `Theme.card`, the ring that cuts the first avatar out of the second.
    final ring = c.isDark ? const Color(0xFF1E1E1E) : const Color(0xFFF2F2F2);
    return ExcludeSemantics(
      child: Align(
        alignment: Alignment.centerRight,
        child: SizedBox(
          width: 84,
          height: 48,
          child: Stack(
            children: [
              Positioned(
                left: 36,
                child: CustomPaint(
                  painter: _DashedCircle(color: c.textTertiary),
                  child: SizedBox.square(
                    dimension: 48,
                    child: Center(child: FliqIcon('plus', size: 18, color: c.textSecondary)),
                  ),
                ),
              ),
              Container(
                width: 48,
                height: 48,
                foregroundDecoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: ring, width: 3),
                ),
                child: PersonAvatar(name: name, size: 48),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedCircle extends CustomPainter {
  const _DashedCircle({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const width = 1.5;
    final radius = size.width / 2 - width / 2;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    final circumference = 2 * math.pi * radius;
    final dashes = (circumference / 8).floor();
    final sweep = 2 * math.pi / dashes;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: size.center(Offset.zero), radius: radius),
        i * sweep,
        sweep / 2,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashedCircle old) => old.color != color;
}

/// How far through the levels the person is, with what the next one is about in the middle. The iPhone's LevelRing.
class LevelRing extends StatefulWidget {
  const LevelRing({super.key, required this.progress, required this.icon});

  final double progress;
  final String icon;

  @override
  State<LevelRing> createState() => _LevelRingState();
}

class _LevelRingState extends State<LevelRing> with SingleTickerProviderStateMixin {
  // 0.2 s still, then 0.9 s to fill, as the iPhone's smooth(duration: 0.9).delay(0.2).
  late final _shown = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..forward();
  late final _fill = CurvedAnimation(parent: _shown, curve: const Interval(0.18, 1, curve: Curves.easeInOut));

  @override
  void dispose() {
    _fill.dispose();
    _shown.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _fill,
        builder: (_, child) => CustomPaint(
          painter: _RingPainter(track: c.wash(0.08), fill: c.warning, progress: widget.progress * _fill.value),
          child: child,
        ),
        child: Center(child: FliqIcon(widget.icon, size: 24, color: c.textPrimary)),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.track, required this.fill, required this.progress});

  final Color track;
  final Color fill;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const width = 5.0;
    final rect = (Offset.zero & size).deflate(width / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    canvas.drawOval(rect, paint..color = track);
    if (progress > 0) canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * progress, false, paint..color = fill);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress || old.track != track || old.fill != fill;
}
