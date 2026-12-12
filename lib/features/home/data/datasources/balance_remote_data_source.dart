import '../../../../core/network/api_client.dart';
import '../../domain/entities/dollar_balance.dart';
import '../models/dollar_balance_model.dart';

final class BalanceRemoteDataSource {
  const BalanceRemoteDataSource(this._api);

  final ApiClient _api;

  Future<DollarBalance> balance() async => DollarBalanceModel.fromJson(await _api.get('/balance'));
}
