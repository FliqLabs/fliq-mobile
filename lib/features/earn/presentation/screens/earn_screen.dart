import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/format/money.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/glass.dart';
import '../../../../core/widgets/ground.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../domain/entities/earn_overview.dart';
import '../cubit/earn_cubit.dart';
import '../cubit/earn_move_cubit.dart';
import '../widgets/earn_parts.dart';
import '../widgets/earn_simulator.dart';
import 'earn_move_screen.dart';

typedef EarnMoveFactory = EarnMoveCubit Function(EarnMoveRequest request);

/// Earn: one job per screen. This one only shows what is in Earn, its rate, and the way in and out. The amount has
/// its own screen ([EarnMoveScreen]).
class EarnScreen extends StatelessWidget {
  const EarnScreen({super.key, this.onAddMoney, this.onMoved, this.hidesBalance = false, this.moves});

  /// Opens the ways to add dollars to fliq, for someone with nothing to put in yet.
  final VoidCallback? onAddMoney;
  final VoidCallback? onMoved;
  final bool hidesBalance;
  final EarnMoveFactory? moves;

  static const disclaimer = 'Rates change daily. Lending carries risk.';

  Future<void> _open(BuildContext context, EarnState state, EarnDirection direction, [EarnProduct? picked]) async {
    if (direction == EarnDirection.into && state.hasNothingToAdd) return onAddMoney?.call();
    final cubit = context.read<EarnCubit>();
    final product = cubit.startingProduct(direction, picked: picked);
    if (product == null) return;
    final request = EarnMoveRequest(
      product: product,
      direction: direction,
      choices: cubit.choices(direction),
      availableCents: direction == EarnDirection.into ? state.spendableCents : null,
    );
    final move = (moves ?? (request) => getIt<EarnMoveCubit>(param1: request))(request);
    await EarnMoveScreen.show(
      context,
      move,
      onMoved: () {
        cubit.moved();
        onMoved?.call();
      },
    );
    await cubit.load();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return BlocBuilder<EarnCubit, EarnState>(
      builder: (context, state) {
        final overview = state.overview;
        return Scaffold(
          body: Ground(
            child: SafeArea(
              child: Column(
                children: [
                  SizedBox(
                    height: 56,
                    width: double.infinity,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Text(
                          'Earn',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: c.textPrimary),
                        ),
                        if (state.isOpen)
                          Positioned(
                            right: 16,
                            child: Semantics(
                              button: true,
                              label: 'How Earn works',
                              child: Pressable(
                                onTap: () => EarnHowItWorks.show(context),
                                child: Glass.circle(
                                  size: 44,
                                  child: FliqIcon('questionmark.circle', size: 22, color: c.textSecondary),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      color: c.textPrimary,
                      backgroundColor: c.surface,
                      onRefresh: context.read<EarnCubit>().load,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        children: [
                          if (overview != null && !overview.isOpen)
                            const EarnNotOpen()
                          else if (overview != null) ...[
                            const SizedBox(height: 48),
                            _Hero(overview: overview, since: state.loadedAt ?? DateTime.now(), hidden: hidesBalance),
                            const SizedBox(height: 36),
                            EarnRise(
                              order: 2,
                              child: _Actions(
                                overview: overview,
                                hasNothingToAdd: state.hasNothingToAdd,
                                onMove: (direction) => _open(context, state, direction),
                              ),
                            ),
                            const SizedBox(height: 28),
                            EarnRise(
                              order: 3,
                              child: EarnSimulator(
                                apy: double.tryParse(overview.hasMoney ? overview.apy : (overview.bestApy ?? '0')) ?? 0,
                              ),
                            ),
                            const SizedBox(height: 32),
                            for (final (index, product) in overview.sorted.indexed)
                              EarnRise(
                                order: 4 + index,
                                child: _Lender(
                                  product: product,
                                  hidden: hidesBalance,
                                  onTap: overview.enabled
                                      ? () => _open(context, state, EarnDirection.into, product)
                                      : null,
                                ),
                              ),
                          ] else if (state.failed)
                            Padding(
                              padding: const EdgeInsets.only(top: 80),
                              child: Text(
                                "We couldn't load Earn just now. Pull down to try again.",
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 15, color: c.textSecondary),
                              ),
                            )
                          else
                            const _Loading(),
                        ],
                      ),
                    ),
                  ),
                  if (state.isOpen)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8, top: 4),
                      child: Text(disclaimer, style: TextStyle(fontSize: 12, color: c.textTertiary)),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.overview, required this.since, required this.hidden});

  final EarnOverview overview;
  final DateTime since;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final showsEarned = !hidden && overview.earnedCents >= 1;
    return Column(
      children: [
        EarnRise(
          order: 0,
          child: Center(
            child: EarnLiveBalance(cents: overview.balanceCents, apy: overview.rate, since: since, hidden: hidden),
          ),
        ),
        const SizedBox(height: 14),
        EarnRise(
          order: 1,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                EarnRatePill(apy: overview.hasMoney ? overview.apy : (overview.bestApy ?? '0')),
                if (showsEarned) ...[
                  const SizedBox(width: 10),
                  Text(
                    '+\$${Money.fromCents(overview.earnedCents)} earned',
                    style: TextStyle(
                      fontSize: 14,
                      color: context.colors.textSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.overview, required this.hasNothingToAdd, required this.onMove});

  final EarnOverview overview;
  final bool hasNothingToAdd;
  final ValueChanged<EarnDirection> onMove;

  @override
  Widget build(BuildContext context) {
    final add = overview.enabled ? () => onMove(EarnDirection.into) : null;
    if (!overview.hasMoney) {
      return PrimaryButton(label: hasNothingToAdd ? 'Add money to start' : 'Start earning', onPressed: add);
    }
    return Row(
      children: [
        Expanded(
          child: _Plain(label: 'Withdraw', onTap: () => onMove(EarnDirection.out)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: PrimaryButton(label: 'Add', onPressed: add),
        ),
      ],
    );
  }
}

/// The quiet button beside the main one: a raised capsule, no outline.
class _Plain extends StatelessWidget {
  const _Plain({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    scale: 0.97,
    onTap: onTap,
    child: Container(
      height: 54,
      alignment: Alignment.center,
      decoration: ShapeDecoration(color: context.colors.surfaceRaised, shape: const StadiumBorder()),
      child: Text(
        label,
        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: context.colors.textPrimary),
      ),
    ),
  );
}

class _Lender extends StatelessWidget {
  const _Lender({required this.product, required this.hidden, this.onTap});

  final EarnProduct product;
  final bool hidden;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      child: Pressable(
        scale: 0.98,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 68),
          child: Row(
            children: [
              EarnProductLogo(id: product.id, size: 40),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  product.name,
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500, color: c.textPrimary),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  EarnOdometer(text: EarnRate.percent(product.apy), size: 17),
                  if (product.balanceCents > 0)
                    Text(
                      hidden ? EarnLiveBalance.hiddenText : '\$${Money.fromCents(product.balanceCents)}',
                      style: TextStyle(
                        fontSize: 14,
                        color: c.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.only(top: 48),
    child: Column(
      children: [
        EarnPlaceholder(width: 180, height: 60),
        SizedBox(height: 14),
        EarnPlaceholder(width: 120, height: 28, radius: 14),
        SizedBox(height: 36),
        EarnPlaceholder(height: 54, radius: 27),
      ],
    ),
  );
}
