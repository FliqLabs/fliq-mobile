import 'package:equatable/equatable.dart';

import '../../../../core/format/money.dart';

/// `GET /earn`: dollars lent from the person's own wallet, with today's rates. Rates are yearly fractions as text
/// ("0.0838" is 8.38%). Amounts are the API's decimal text, read into whole cents.
final class EarnOverview extends Equatable {
  const EarnOverview({
    required this.enabled,
    required this.balanceUsd,
    required this.earnedUsd,
    required this.apy,
    required this.perDayUsd,
    required this.products,
  });

  final bool enabled;
  final String balanceUsd;
  final String earnedUsd;
  final String apy;
  final String perDayUsd;
  final List<EarnProduct> products;

  int get balanceCents => Money.cents(balanceUsd);
  int get earnedCents => Money.cents(earnedUsd);
  bool get hasMoney => balanceCents > 0;
  double get rate => double.tryParse(apy) ?? 0;

  /// Money already in always has its way out, even once Earn is closed to the account.
  bool get isOpen => enabled || hasMoney;

  /// The best rate on offer, for Home before anything is put in.
  String? get bestApy => products.isEmpty ? null : sorted.first.apy;

  /// Best rate first.
  List<EarnProduct> get sorted => [...products]..sort((a, b) => b.rate.compareTo(a.rate));

  List<EarnProduct> get withMoney => sorted.where((product) => product.balanceCents > 0).toList();

  @override
  List<Object?> get props => [enabled, balanceUsd, earnedUsd, apy, perDayUsd, products];
}

final class EarnProduct extends Equatable {
  const EarnProduct({
    required this.id,
    required this.name,
    required this.description,
    required this.apy,
    required this.supplyApy,
    required this.rewardsApy,
    required this.balanceUsd,
    required this.balanceKnown,
  });

  final String id;
  final String name;
  final String description;
  final String apy;
  final String supplyApy;
  final String rewardsApy;
  final String balanceUsd;
  final bool balanceKnown;

  double get rate => double.tryParse(apy) ?? 0;
  int get balanceCents => Money.cents(balanceUsd);

  @override
  List<Object?> get props => [id, name, description, apy, supplyApy, rewardsApy, balanceUsd, balanceKnown];
}

enum EarnDirection {
  into('in'),
  out('out');

  const EarnDirection(this.wire);

  /// What the API calls it.
  final String wire;
}

abstract final class EarnRate {
  /// "8.38%" from "0.0838".
  static String percent(String fraction) => '${((double.tryParse(fraction) ?? 0) * 100).toStringAsFixed(2)}%';

  /// About what [cents] earns in a year at [rate], in cents. An estimate: rates move.
  static int yearlyCents(int cents, double rate) => (cents * rate).floor();
}

/// Where a drafted move or send is, from `GET /money/sends/{id}`.
enum SendProgress {
  pending,
  confirmed,
  failed;

  static SendProgress read(String state) => switch (state) {
    'confirmed' => confirmed,
    'failed' => failed,
    _ => pending,
  };
}
