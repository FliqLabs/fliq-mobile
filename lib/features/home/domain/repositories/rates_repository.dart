import '../../../../core/error/result.dart';
import '../entities/home_rate.dart';

abstract interface class RatesRepository {
  /// The live payout rate for a lowercase currency code, from the public rates endpoint.
  Future<Result<HomeRate>> rate(String currency);
}
