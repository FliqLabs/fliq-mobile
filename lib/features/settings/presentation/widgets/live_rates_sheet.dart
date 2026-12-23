import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/hero_amount.dart';
import '../../../../core/widgets/pressable.dart';
import '../../domain/entities/live_rate.dart';
import '../cubit/live_rate_cubit.dart';

/// Settings > Live rates: the live dollar to naira rate next to the official and street references.
class LiveRatesSheet extends StatelessWidget {
  const LiveRatesSheet({super.key});

  static Future<void> show(BuildContext context, {LiveRateCubit? cubit}) {
    final rates = cubit ?? (getIt<LiveRateCubit>()..load());
    return showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: context.colors.sheet,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (_) => BlocProvider.value(
        value: rates,
        child: const FractionallySizedBox(heightFactor: 0.5, child: LiveRatesSheet()),
      ),
    ).whenComplete(rates.close);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final rate = context.watch<LiveRateCubit>().state;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          SizedBox(
            height: 76,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Text(
                  'Live rates',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500, color: c.textPrimary),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: Pressable(
                    onTap: () => Navigator.of(context).maybePop(),
                    child: Glass.circle(
                      size: 44,
                      child: FliqIcon('xmark', size: 18, color: c.textPrimary, semanticLabel: 'Close'),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (rate == null)
            Padding(
              padding: const EdgeInsets.only(top: 40),
              child: SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(strokeWidth: 2, color: c.textSecondary),
              ),
            )
          else ...[
            const SizedBox(height: 8),
            Text(r'$1 after fees', style: TextStyle(fontSize: 13, color: c.textSecondary)),
            const SizedBox(height: 4),
            HeroAmount(symbol: rate.symbol, value: LiveRate.twoPlaces(rate.rate), size: 48),
            const SizedBox(height: 4),
            Text('Paid out by ${rate.providerName}', style: TextStyle(fontSize: 13, color: c.textSecondary)),
            const SizedBox(height: 20),
            _Facts(rate: rate),
          ],
        ],
      ),
    );
  }
}

class _Facts extends StatelessWidget {
  const _Facts({required this.rate});

  final LiveRate rate;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    String money(double value) => '${rate.symbol}${LiveRate.twoPlaces(value)}';
    final rows = [
      ('Before fees', money(rate.beforeFees)),
      if (rate.official case final official?) ('Official close', money(official)),
      if (rate.p2p case final p2p?) ('P2P median', money(p2p)),
      if (rate.change24h case final change?)
        ('Change today', '${change >= 0 ? '+' : '-'}${(change.abs() * 100).toStringAsFixed(2)}%'),
    ];
    return Glass(
      radius: 16,
      child: Column(
        children: [
          for (final (index, (label, value)) in rows.indexed)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              decoration: BoxDecoration(
                border: index == rows.length - 1 ? null : Border(bottom: BorderSide(color: c.rowDivider)),
              ),
              child: Row(
                children: [
                  Text(label, style: TextStyle(fontSize: 15, color: c.textSecondary)),
                  const Spacer(),
                  Text(
                    value,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: c.textPrimary),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
