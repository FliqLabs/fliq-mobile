import '../../../../core/error/result.dart';
import '../entities/activity_item.dart';

abstract interface class ActivityRepository {
  Future<Result<ActivityPage>> page({String? cursor, int limit = 25});
}
