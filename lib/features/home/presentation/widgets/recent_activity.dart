import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_type.dart';
import '../../../../core/widgets/coins/coin_scene.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../activity/domain/entities/activity_item.dart';
import '../../../activity/domain/entities/activity_line.dart';
import '../../../activity/presentation/cubit/activity_cubit.dart';
import '../../../activity/presentation/widgets/activity_detail_sheet.dart';
import '../../../activity/presentation/widgets/activity_row.dart';
import '../../../flight/presentation/cubit/flight_cubit.dart';
import '../../../root/presentation/screens/root_screen.dart';

/// Home's Recent card: the newest four that finished, with See all opening Activity. It is always there: before the
/// first one, it says so. Money still on its way sits under it in its own live card.
class RecentActivity extends StatelessWidget {
  const RecentActivity({super.key});

  static const emptyHeight = 134.0;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ActivityCubit>().state;
    final recent = state.recent;
    // Money the pill at the top already shows isn't shown twice.
    final flight = FlightCubit.maybeOf(context);
    if (flight != null) context.watch<FlightCubit>();
    final moving = [
      for (final line in state.moving)
        if (flight == null || (!flight.shows(line) && !flight.hasEnded(line))) line,
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text('Recent', style: TextStyle(fontSize: 22, color: context.colors.textSecondary)),
              const Spacer(),
              Pressable(
                onTap: () => RootTabs.select(context, RootTab.activity) ? null : context.push(Routes.activity),
                child: Row(
                  children: [
                    Text('See all', style: TextStyle(fontSize: 15, color: context.colors.textSecondary)),
                    const SizedBox(width: 6),
                    FliqIcon('arrow.up.right', size: 14, color: context.colors.textSecondary),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (recent.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            // Glass, as the iPhone's `fliqGlass`, the same as the empty card.
            decoration: BoxDecoration(
              color: context.colors.glassFill,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: context.colors.glassStroke),
            ),
            child: Column(
              children: [
                for (final line in recent)
                  ActivityRow(
                    line: line,
                    boxed: false,
                    compact: true,
                    onTap: () => ActivityDetailSheet.show(context, line),
                  ),
              ],
            ),
          )
        else if (state.hasLoaded)
          _NoTransactionsYet(isStarting: state.moving.isNotEmpty || (flight?.state.isOnHome ?? false))
        else
          Semantics(
            label: 'Loading activity',
            child: Container(
              height: emptyHeight,
              decoration: BoxDecoration(color: context.colors.surface, borderRadius: BorderRadius.circular(26)),
            ),
          ),
        for (final line in moving) ...[
          const SizedBox(height: 12),
          InProgressCard(line: line, onTap: () => ActivityDetailSheet.show(context, line)),
        ],
      ],
    );
  }
}

CoinDraw _strollOn(Color line) => (canvas, size, t) {
  final floor = size.height - 1;
  canvas.drawRect(
    Rect.fromLTWH(0, floor, size.width, 1),
    Paint()
      ..shader = LinearGradient(colors: [line.withValues(alpha: 0), line, line.withValues(alpha: 0)])
          .createShader(Rect.fromLTWH(size.width * 0.12, 0, size.width * 0.76, 1)),
  );
  CoinStroll(size: size, radius: 18, floor: floor).coin(t).paint(canvas);
};

class _NoTransactionsYet extends StatelessWidget {
  const _NoTransactionsYet({required this.isStarting});

  final bool isStarting;

  @override
  Widget build(BuildContext context) => Container(
    height: RecentActivity.emptyHeight,
    width: double.infinity,
    decoration: BoxDecoration(
      color: context.colors.glassFill,
      borderRadius: BorderRadius.circular(26),
      border: Border.all(color: context.colors.glassStroke),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        // A dollar rolls through, turns into naira and rolls on, along a soft floor line.
        SizedBox(
          height: 64,
          width: double.infinity,
          child: CoinScene(still: 2.3, draw: _strollOn(context.colors.wash(0.16))),
        ),
        const SizedBox(height: 12),
        Text(
          isStarting ? 'Your first one is on its way' : 'No transactions yet',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: context.colors.textPrimary),
        ),
        const SizedBox(height: 3),
        Text(
          isStarting ? 'It shows up here when it lands.' : 'Add or send money and it shows up here.',
          style: TextStyle(fontSize: 14, color: context.colors.textSecondary),
        ),
      ],
    ),
  );
}

/// Money still on its way, under Recent, with a turning ring and a running clock. Tapping it opens the same detail
/// as Activity. It goes on its own when the money lands.
class InProgressCard extends StatefulWidget {
  const InProgressCard({super.key, required this.line, required this.onTap});

  final ActivityLine line;
  final VoidCallback onTap;

  /// "₦68,816 to DARA OKONKWO", "$3.41 on its way to your balance".
  static String headline(ActivityLine line) {
    final amount = line.amount.replaceAll(RegExp('^[+−-]'), '');
    return line.category == 'Deposit' ? '$amount on its way to your balance' : '$amount to ${line.title}';
  }

  /// "With Paycrest · 0:09". After an hour the clock stops being useful, so it says when it started.
  static String detail(ActivityLine line, DateTime now) {
    final how = switch (line.category) {
      'Cash out' => line.fact('Paid out by') == null ? 'Paying out' : 'With ${line.fact('Paid out by')}',
      'Deposit' =>
        line.title == ActivityItem.bankPartyName
            ? 'From your bank'
            : line.fact('Network') == null
            ? 'Arriving'
            : 'From ${line.fact('Network')}',
      _ => 'Sending',
    };
    final seconds = now.difference(line.date).inSeconds.clamp(0, 1 << 31);
    if (seconds >= 3600) return '$how · started ${DateFormat('HH:mm').format(line.date.toLocal())}';
    return '$how · ${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  @override
  State<InProgressCard> createState() => _InProgressCardState();
}

class _InProgressCardState extends State<InProgressCard> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Pressable(
    scale: 0.98,
    onTap: widget.onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: context.colors.glassFill,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: context.colors.glassStroke),
      ),
      child: Row(
        children: [
          ActivityMark(badge: widget.line.badge, size: 40, moving: true),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  InProgressCard.headline(widget.line),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: context.colors.textPrimary),
                ),
                const SizedBox(height: 4),
                Text(
                  InProgressCard.detail(widget.line, DateTime.now()),
                  style: TextStyle(fontSize: 13, color: context.colors.textSecondary, fontFeatures: AppType.tabular),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FliqIcon('chevron.right', size: 20, color: context.colors.textTertiary),
        ],
      ),
    ),
  );
}
