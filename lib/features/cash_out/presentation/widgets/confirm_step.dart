import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/format/money.dart';
import '../../../../core/format/names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/detail_card.dart';
import '../../../../core/widgets/fliq_icon.dart';
import '../../../../core/widgets/hero_amount.dart';
import '../../../../core/widgets/institution_logo.dart';
import '../../../../core/widgets/primary_button.dart';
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
                MoneyCrossing(usd: DollarAmount.decimal(quote.usdCents), payee: state.payee, country: country),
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
                      'Banks are slow right now, so it can take up to an hour.',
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
          PrimaryButton(
            label: 'Send $receive',
            icon: 'touchid',
            isLoading: state.isSending,
            onPressed: state.canSend ? cubit.send : null,
          ),
      ],
    );
  }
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

/// What is about to happen: dollars leave the balance and land in the account.
class MoneyCrossing extends StatelessWidget {
  const MoneyCrossing({super.key, required this.usd, required this.payee, required this.country});

  static const _size = 64.0;

  final String usd;
  final BankPayee payee;
  final PayoutCountry country;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: _End(
          title: Money.dollars(usd),
          detail: 'From your balance',
          mark: Container(
            width: _size,
            height: _size,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: context.colors.surfaceRaised, shape: BoxShape.circle),
            child: Text(
              '\$',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w300, color: context.colors.textPrimary),
            ),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(top: _size / 2 - 10),
        child: FliqIcon('arrow.right', size: 20, color: context.colors.textTertiary),
      ),
      Expanded(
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
                    border: Border.all(color: context.colors.canvas, width: 2),
                  ),
                  child: CountryFlag(country: country, size: 24),
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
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
