import '../../../../core/error/result.dart';
import '../entities/activity_item.dart';

abstract interface class ActivityRepository {
  /// One page, newest first. The first page is kept, in memory and on the phone, for the next screen and launch.
  Future<Result<ActivityPage>> page({String? cursor, int limit = 25});

  /// The first page as last read in this session, with no wait. Null before anything was read.
  ActivityPage? get last;

  /// The first page as last read, from this session or the one before.
  Future<ActivityPage?> remembered();

  /// Signing out: the next account must not see this one's history.
  Future<void> forget();
}
