import '../../../../core/network/api_client.dart';
import '../../domain/entities/home_rate.dart';

/// `GET /rates/usdc/{currency}`: public, so it needs no session, as the iPhone's `api.rate(.usdc, currency)`.
final class RatesRemoteDataSource {
  const RatesRemoteDataSource(this._api);

  final ApiClient _api;

  Future<HomeRate> rate(String currency) async {
    final code = currency.toLowerCase();
    final json = await _api.get('/rates/usdc/$code', auth: false);
    final rate = json['rate'];
    final perDollar = switch (rate) {
      final num value => value.toDouble(),
      final String text => double.tryParse(text) ?? 0,
      _ => 0.0,
    };
    final answered = (json['currency'] as String?)?.toLowerCase() ?? code;
    return HomeRate(currency: answered, perDollar: perDollar);
  }
}
