import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format/money.dart';
import '../../../../core/format/names.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/coins/coin.dart';
import '../../../../core/widgets/coins/coin_scene.dart';
import '../../../../core/widgets/detail_card.dart';
import '../../../../core/widgets/hero_amount.dart';
import '../../../../core/widgets/institution_logo.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/swipe_to_send.dart';
import '../../../flight/domain/flight_trip.dart';
import '../../../flight/presentation/cubit/flight_cubit.dart';
import '../../../pay/domain/entities/dollar_amount.dart';
import '../../../pay/domain/entities/payee.dart';
import '../../domain/entities/local_money.dart';
import '../../domain/entities/payout_country.dart';
import '../cubit/cash_out_cubit.dart';
import 'country_flag.dart';

/// What lands, at a rate held for two minutes. The passkey sends it.
class ConfirmStep extends StatelessWidget {
  const ConfirmStep({super.key, required this.state});

  final CashOutState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CashOutCubit>();
    final quote = state.quote!;
    final country = state.country;
    final symbol = country.currency == quote.currency ? country.symbol : '${quote.currency} ';
    final receive = LocalMoney.whole(symbol, quote.receiveHundredths);
    final problem = state.overBalanceWithFeesMessage ?? state.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 20),
                MoneyCrossing(
                  usd: DollarAmount.decimal(quote.usdCents),
                  payee: state.payee,
                  country: country,
                  symbol: symbol.trim(),
                ),
                const SizedBox(height: 30),
                Text(
                  '${Names.titleCase(quote.toName)} gets',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 16, color: context.colors.textSecondary),
                ),
                const SizedBox(height: 6),
                Center(
                  child: HeroAmount(symbol: symbol.trim(), value: receive.substring(symbol.length)),
                ),
                const SizedBox(height: 28),
                DetailCard(
                  rows: [
                    DetailRow(label: 'Rate after fees', value: '\$1 = ${LocalMoney.rate(symbol, quote.rateE4)}'),
                    DetailRow(label: 'Fees', value: LocalMoney.fee(symbol, quote.feeHundredths)),
                    const DetailRow(label: 'Arrives', value: 'Usually in minutes'),
                  ],
                ),
                if (problem == null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                    child: Text(
                      "Banks are slow right now, so it can take up to an hour. We'll tell you the moment it lands.",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: context.colors.textTertiary),
                    ),
                  ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
        _Countdown(state: state),
        const SizedBox(height: 14),
        if (problem != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Text(
              problem,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: context.colors.warning),
            ),
          ),
        if (state.isExpired)
          PrimaryButton(label: 'Get a new quote', isLoading: state.isQuoting, onPressed: cubit.newQuote)
        else if (state.isOverBalanceWithFees && (state.mostWithFees ?? 0) > 0)
          PrimaryButton(
            label: 'Cash out ${Money.dollars(DollarAmount.decimal(state.mostWithFees!))} instead',
            isLoading: state.isQuoting,
            onPressed: cubit.useMostWithFees,
          )
        else
          SwipeToSend(
            title: 'Slide to send $receive',
            workingTitle: 'Sending',
            isWorking: state.isSending,
            isEnabled: state.canSend,
            onSlid: () => _send(context, receive),
          ),
      ],
    );
  }
}

/// The coins cross while the send is handed over, and the person is back on Home with it at the top, as on the iPhone.
Future<void> _send(BuildContext context, String receive) async {
  final cubit = context.read<CashOutCubit>();
  final flight = FlightCubit.maybeOf(context);
  final router = GoRouter.maybeOf(context);
  final state = cubit.state;
  final quote = state.quote;
  if (quote == null) return;
  if (flight == null) return cubit.send();
  final symbol = receive.substring(0, receive.indexOf(RegExp(r'\d')));
  final holder = Names.titleCase(quote.toName);
  final trip = FlightTrip(
    to: holder,
    amount: receive,
    dollars: quote.usdCents / 100,
    arriving: quote.receiveHundredths / 100,
    symbol: symbol,
    decimals: 0,
    coin: symbol == '₦' ? naira : CashFace(symbol.trim()),
    place: FlightPlace(
      name: state.payee.bankName,
      logoKey: state.payee.logoKey,
      holder: holder,
      detail: '•••• ${state.payee.last4}',
    ),
  );
  final animated = !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
  await cubit.send(onSigned: () => flight.begin(trip, animated: animated));
  if (cubit.isClosed || cubit.state.step != CashOutStep.tracking) return flight.cancel(trip.id);
  final cashOutId = cubit.state.quote?.cashOutId;
  await flight.accept(trip.id, key: cashOutId ?? cubit.state.cashOut?.id);
  if (cashOutId != null) flight.follow(cashOutId);
  router?.go(Routes.home);
}

class _Countdown extends StatelessWidget {
  const _Countdown({required this.state});

  final CashOutState state;

  @override
  Widget build(BuildContext context) {
    final left = state.secondsLeft;
    final total = CashOutState.quoteLifetime.inSeconds;
    return Column(
      children: [
        Row(
          children: [
            Text(
              state.isExpired ? 'Rate expired' : 'Rate held for',
              style: TextStyle(fontSize: 13, color: context.colors.textSecondary),
            ),
            const Spacer(),
            Text(
              '${left ~/ 60}:${(left % 60).toString().padLeft(2, '0')}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: context.colors.textPrimary,
                fontFeatures: [const FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(
            value: left / total,
            minHeight: 4,
            color: context.colors.textPrimary,
            backgroundColor: context.colors.surfaceRaised,
          ),
        ),
      ],
    );
  }
}

/// What is about to happen, as a picture: dollars leave the balance, turn into the other money halfway, and go into the
/// bank. The iPhone's MoneyCrossing.
class MoneyCrossing extends StatelessWidget {
  const MoneyCrossing({super.key, required this.usd, required this.payee, required this.country, this.symbol = '₦'});

  static const _size = 68.0;
  static const _column = 132.0;

  final String usd;
  final BankPayee payee;
  final PayoutCountry country;
  final String symbol;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned(
        left: 0,
        right: 0,
        top: 0,
        height: _size,
        child: CoinScene(still: 2.9, draw: _coins),
      ),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: _column,
            child: _End(
              title: Money.dollars(usd),
              detail: 'From your balance',
              mark: const SizedBox.square(dimension: _size),
            ),
          ),
          const Spacer(),
          SizedBox(
            width: _column,
            child: _End(
              title: payee.bankName,
              detail: 'Ending ${payee.last4}',
              mark: Stack(
                clipBehavior: Clip.none,
                children: [
                  InstitutionLogo(name: payee.bankName, logoKey: payee.logoKey, size: _size),
                  Positioned(
                    right: -6,
                    bottom: -5,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: context.colors.surface,
                        shape: BoxShape.circle,
                        border: Border.all(color: context.colors.canvas, width: 3),
                      ),
                      child: CountryFlag(country: country, size: 24),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ],
  );

  void _coins(Canvas canvas, Size size, double t) {
    final from = Offset(_column / 2, size.height / 2);
    final to = Offset(size.width - _column / 2, size.height / 2);
    final crossing = CoinCrossing(
      from: usdc,
      to: symbol == '₦' ? naira : CashFace(symbol),
      radius: 12,
      start: from,
      end: to,
    );
    // Already under way as the screen opens, so it reads at a glance.
    for (final coin in crossing.coins(t + 1.9).reversed) {
      coin.paint(canvas);
    }
    const radius = _size / 2;
    Coin(
      center: from,
      radius: radius,
      pitch: 0.2,
      yaw: 0.22 * math.sin(t * 0.9),
      front: usdc,
      thickness: radius * 0.2,
    ).paint(canvas);
  }
}

class _End extends StatelessWidget {
  const _End({required this.title, required this.detail, required this.mark});

  final String title;
  final String detail;
  final Widget mark;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      mark,
      const SizedBox(height: 12),
      Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: context.colors.textPrimary),
      ),
      const SizedBox(height: 3),
      Text(detail, style: TextStyle(fontSize: 13, color: context.colors.textSecondary)),
    ],
  );
}
