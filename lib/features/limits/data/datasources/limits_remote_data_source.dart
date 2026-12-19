import '../../../../core/format/money.dart';
import '../../../../core/network/api_client.dart';
import '../../../pay/domain/entities/dollar_amount.dart';
import '../../domain/entities/limits.dart';

final class LimitsRemoteDataSource {
  const LimitsRemoteDataSource(this._api);

  final ApiClient _api;

  Future<Limits> limits() async => read(await _api.get('/me/limits'));

  /// `daily_limit` is always sent: null removes the limit.
  Future<Limits> setDailyLimit(int? cents) async =>
      read(await _api.put('/me/limits', body: {'daily_limit': cents == null ? null : DollarAmount.decimal(cents)}));

  Future<Limits> cancelPending() async => read(await _api.delete('/me/limits/pending'));

  static Limits read(Json json) {
    final pending = json['pending'];
    return Limits(
      limitCents: _cents(json['daily_limit']),
      spentCents: _cents(json['spent_today']) ?? 0,
      remainingCents: _cents(json['remaining']),
      pending: pending is Json
          ? PendingLimit(
              limitCents: _cents(pending['daily_limit']),
              effectiveAt: DateTime.parse(pending['effective_at'] as String),
            )
          : null,
    );
  }

  static int? _cents(Object? decimal) => decimal is String ? Money.cents(decimal) : null;
}
