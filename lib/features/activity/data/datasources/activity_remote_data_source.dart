import '../../../../core/network/api_client.dart';
import '../../domain/entities/activity_item.dart';
import '../models/activity_model.dart';

final class ActivityRemoteDataSource {
  const ActivityRemoteDataSource(this._api);

  final ApiClient _api;

  Future<ActivityPage> page({String? cursor, required int limit}) async =>
      ActivityModel.page(await _api.get('/activity', query: {'filter': 'mine', 'limit': '$limit', 'cursor': ?cursor}));
}
