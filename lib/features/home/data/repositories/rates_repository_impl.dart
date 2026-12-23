import '../../../../core/error/guard.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/home_rate.dart';
import '../../domain/repositories/rates_repository.dart';
import '../datasources/rates_remote_data_source.dart';

final class RatesRepositoryImpl implements RatesRepository {
  const RatesRepositoryImpl(this._remote);

  final RatesRemoteDataSource _remote;

  @override
  Future<Result<HomeRate>> rate(String currency) => guard(() => _remote.rate(currency));
}
