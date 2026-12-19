import 'dart:async';

import '../../../../core/error/guard.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/activity_item.dart';
import '../../domain/repositories/activity_repository.dart';
import '../datasources/activity_cache.dart';
import '../datasources/activity_remote_data_source.dart';

final class ActivityRepositoryImpl implements ActivityRepository {
  ActivityRepositoryImpl(this._remote, [ActivityCache? cache]) : _cache = cache ?? MemoryActivityCache();

  final ActivityRemoteDataSource _remote;
  final ActivityCache _cache;
  ActivityPage? _last;

  @override
  ActivityPage? get last => _last;

  @override
  Future<Result<ActivityPage>> page({String? cursor, int limit = 25}) async {
    final result = await guard(() => _remote.page(cursor: cursor, limit: limit));
    if (result case Ok(:final value) when cursor == null) {
      _last = value;
      unawaited(_cache.save(value.items));
    }
    return result;
  }

  @override
  Future<ActivityPage?> remembered() async {
    if (_last case final last?) return last;
    final items = await _cache.read();
    return items == null ? null : ActivityPage(items: items);
  }

  @override
  Future<void> forget() async {
    _last = null;
    await _cache.clear();
  }
}
