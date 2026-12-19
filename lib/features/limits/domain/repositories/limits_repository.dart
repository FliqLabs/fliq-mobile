import '../../../../core/error/result.dart';
import '../entities/limits.dart';

abstract interface class LimitsRepository {
  Future<Result<Limits>> limits();

  /// A first or lower limit applies at once. A higher one, or null to remove the limit, waits 24 hours.
  Future<Result<Limits>> setDailyLimit(int? cents);

  Future<Result<Limits>> cancelPending();
}
