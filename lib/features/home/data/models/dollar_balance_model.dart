import '../../domain/entities/dollar_balance.dart';

extension DollarBalanceModel on DollarBalance {
  static DollarBalance fromJson(Map<String, dynamic> json) {
    final home = json['home'] as Map<String, dynamic>?;
    return DollarBalance(
      usd: json['usd'] as String,
      onTheWayUsd: json['on_the_way_usd'] as String,
      nairaPerDollar: home?['currency'] == 'NGN' ? double.tryParse(home!['rate'] as String) : null,
    );
  }
}
