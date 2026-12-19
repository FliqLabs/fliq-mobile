import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/format/money.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/coins/coin_scene.dart';
import '../../../../core/widgets/logo_stack.dart';
import '../../../../core/widgets/nigeria_flag.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../activity/domain/entities/activity_item.dart';
import '../../../earn/domain/entities/earn_overview.dart';
import '../../domain/entities/month_summary.dart';
import 'balance_view.dart';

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
  });

  static const height = 184.0;
  static const dwell = Duration(seconds: 5);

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

  @override
  State<HomeCards> createState() => _HomeCardsState();
}

class _HomeCardsState extends State<HomeCards> {
  final _pages = PageController();
  Timer? _timer;
  int _page = 0;

  List<Widget> get _cards => [
    _MonthCard(
      summary: MonthSummary.of(widget.history, now: widget.now),
      hidden: widget.hidesBalance,
      now: widget.now,
    ),
    if (widget.fliqName != null)
      Pressable(
        scale: 0.98,
        onTap: widget.onGetPaid,
        child: _GetPaidCard(name: widget.fliqName!),
      ),
    Pressable(
      scale: 0.98,
      onTap: widget.onSend,
      child: _CashOutCard(nairaPerDollar: widget.nairaPerDollar),
    ),
    if (widget.earn case final earn? when earn.enabled)
      Pressable(
        scale: 0.98,
        onTap: widget.onEarn,
        child: _EarnCard(earn: earn, hidden: widget.hidesBalance),
      ),
  ];

  @override
  void initState() {
    super.initState();
    _wait();
  }

  void _wait() {
    _timer?.cancel();
    _timer = Timer(HomeCards.dwell, () {
      if (!mounted || !_pages.hasClients) return;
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
              for (final card in cards) Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: card),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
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
      ],
    );
  }
}

class _CardStyle extends StatelessWidget {
  const _CardStyle({required this.tint, required this.child, this.strength = 0.28});

  final Color tint;
  final double strength;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: context.colors.ink(0x0F)),
        gradient: RadialGradient(
          center: Alignment.topRight,
          radius: 1.3,
          colors: [
            tint.withValues(alpha: strength),
            context.colors.surface.withValues(alpha: 0),
          ],
        ),
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: context.colors.textPrimary),
        child: child,
      ),
    );
  }
}

class _MonthCard extends StatelessWidget {
  const _MonthCard({required this.summary, required this.hidden, this.now});

  static final _dollars = NumberFormat('#,##0.00', 'en_US');

  final MonthSummary summary;
  final bool hidden;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final month = DateFormat.MMMM('en_US').format(now ?? DateTime.now());
    final moneyIn = _dollars.format(summary.moneyIn);
    final dot = moneyIn.indexOf('.');
    return _CardStyle(
      tint: AppColors.brandGlow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(
                  'In this $month',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 15, color: context.colors.textTertiary),
                ),
              ),
              const SizedBox(width: 8),
              _chip(context, hidden ? 'Out ${BalanceView.hidden}' : 'Out \$${_dollars.format(summary.moneyOut)}'),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text.rich(
                    hidden
                        ? const TextSpan(text: BalanceView.hidden)
                        : TextSpan(
                            text: '\$${moneyIn.substring(0, dot)}',
                            children: [
                              TextSpan(
                                text: moneyIn.substring(dot),
                                style: TextStyle(color: context.colors.textTertiary),
                              ),
                            ],
                          ),
                    style: const TextStyle(fontSize: 42, fontWeight: FontWeight.w700, height: 1.1),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    hidden ? BalanceView.hidden : Money.naira(summary.cashedOutNaira.toDouble()),
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: context.colors.textSecondary),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    summary.cashOuts == 1 ? 'cashed out · 1 time' : 'cashed out · ${summary.cashOuts} times',
                    style: TextStyle(fontSize: 12, color: context.colors.textTertiary),
                  ),
                ],
              ),
            ],
          ),
          const Spacer(),
          SizedBox(
            height: 58,
            child: _MonthBars(summary: summary, muted: hidden),
          ),
        ],
      ),
    );
  }

  Widget _chip(BuildContext context, String title) => Container(
    height: 22,
    padding: const EdgeInsets.symmetric(horizontal: 8),
    decoration: BoxDecoration(color: context.colors.ink(0x14), borderRadius: BorderRadius.circular(7)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.north_east_rounded, size: 10, color: context.colors.textSecondary),
        const SizedBox(width: 4),
        Text(
          title,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: context.colors.textSecondary),
        ),
      ],
    ),
  );
}

class _MonthBars extends StatelessWidget {
  const _MonthBars({required this.summary, required this.muted});

  static const barWidth = 3.5;

  final MonthSummary summary;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final levels = muted ? [for (final _ in summary.days) MonthSummary.floor] : summary.levels;
    final count = summary.daysInMonth > levels.length ? summary.daysInMonth : levels.length;
    return LayoutBuilder(
      builder: (context, box) => Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (var index = 0; index < count; index++)
            Container(
              width: barWidth,
              height: (box.maxHeight * (index < levels.length ? levels[index] : MonthSummary.floor)).clamp(
                barWidth,
                box.maxHeight,
              ),
              decoration: ShapeDecoration(color: _color(context, index, levels.length), shape: const StadiumBorder()),
            ),
        ],
      ),
    );
  }

  Color _color(BuildContext context, int index, int today) {
    final c = context.colors;
    if (index >= today) return c.ink(0x12);
    if (muted) return c.ink(0x29);
    return index == today - 1 ? c.textPrimary : c.ink(0x42);
  }
}

class _GetPaidCard extends StatelessWidget {
  const _GetPaidCard({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return _CardStyle(
      tint: AppColors.brand,
      strength: 0.45,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Get paid by name', style: TextStyle(fontSize: 13, color: context.colors.textSecondary)),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '@${name.split('.').first}',
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Anyone on fliq pays you in seconds, no fee.',
                  maxLines: 2,
                  style: TextStyle(fontSize: 13, color: context.colors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: context.colors.glassFill,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: context.colors.glassStroke),
            ),
            child: Icon(Icons.qr_code_2_rounded, size: 44, color: context.colors.textPrimary),
          ),
        ],
      ),
    );
  }
}

class _CashOutCard extends StatelessWidget {
  const _CashOutCard({this.nairaPerDollar});

  final double? nairaPerDollar;

  @override
  Widget build(BuildContext context) {
    final rate = nairaPerDollar;
    return _CardStyle(
      tint: context.colors.confirmed,
      strength: 0.4,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const NigeriaFlag(size: 22),
              const SizedBox(width: 8),
              Container(
                height: 30,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                alignment: Alignment.center,
                decoration: ShapeDecoration(color: context.colors.frostChip, shape: const StadiumBorder()),
                child: Text(
                  rate == null ? 'Live naira rate' : '\$1 = ${Money.naira(rate)}',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const Spacer(),
          const Text('Send to any Nigerian bank', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Just paste the account number.',
                  style: TextStyle(fontSize: 14, color: context.colors.textSecondary),
                ),
              ),
              const LogoStack(
                size: 22,
                assets: [
                  'assets/logos/banks/opay.png',
                  'assets/logos/banks/gtbank.png',
                  'assets/logos/banks/access-bank.png',
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Before anything is in, the best rate on offer. After, what is earning and what it has made.
class _EarnCard extends StatelessWidget {
  const _EarnCard({required this.earn, required this.hidden});

  final EarnOverview earn;
  final bool hidden;

  static String titleOf(EarnOverview earn, {required bool hidden}) => !earn.hasMoney
      ? 'Earn on your dollars'
      : hidden
      ? 'Earning'
      : '\$${Money.fromCents(earn.balanceCents)} earning';

  static String detailOf(EarnOverview earn, {required bool hidden}) => !earn.hasMoney
      ? 'Up to ${EarnRate.percent(earn.bestApy ?? '0')} a year'
      : hidden
      ? '${EarnRate.percent(earn.apy)} a year'
      : '+\$${Money.fromCents(earn.earnedCents)} at ${EarnRate.percent(earn.apy)} a year';

  @override
  Widget build(BuildContext context) {
    return _CardStyle(
      tint: context.colors.confirmed,
      strength: 0.3,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  titleOf(earn, hidden: hidden),
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  detailOf(earn, hidden: hidden),
                  style: TextStyle(fontSize: 14, color: context.colors.textSecondary),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 140,
            child: CoinScene(
              still: 4,
              draw: (canvas, size, t) => paintCoins(canvas, CoinStacks(size: size, radius: 19).coins(t)),
            ),
          ),
        ],
      ),
    );
  }
}
