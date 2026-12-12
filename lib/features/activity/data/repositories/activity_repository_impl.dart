import '../../../../core/error/guard.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/activity_item.dart';
import '../../domain/repositories/activity_repository.dart';
import '../datasources/activity_remote_data_source.dart';

final class ActivityRepositoryImpl implements ActivityRepository {
  const ActivityRepositoryImpl(this._remote);

  final ActivityRemoteDataSource _remote;

  @override
  Future<Result<ActivityPage>> page({String? cursor, int limit = 25}) =>
      guard(() => _remote.page(cursor: cursor, limit: limit));
}
