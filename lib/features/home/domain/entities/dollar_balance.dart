import 'package:equatable/equatable.dart';

final class DollarBalance extends Equatable {
  const DollarBalance({required this.usd, required this.onTheWayUsd, this.nairaPerDollar});

  final String usd;
  final String onTheWayUsd;
  final double? nairaPerDollar;

  double? get aboutNaira => nairaPerDollar == null ? null : (double.tryParse(usd) ?? 0) * nairaPerDollar!;

  bool get hasMoneyOnTheWay => (double.tryParse(onTheWayUsd) ?? 0) > 0;

  @override
  List<Object?> get props => [usd, onTheWayUsd, nairaPerDollar];
}
