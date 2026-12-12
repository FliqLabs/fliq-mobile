import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/activity_item.dart';
import '../../domain/repositories/activity_repository.dart';

final class ActivityState extends Equatable {
  const ActivityState({
    this.items = const [],
    this.nextCursor,
    this.isLoading = false,
    this.hasLoaded = false,
    this.error,
  });

  final List<ActivityItem> items;
  final String? nextCursor;
  final bool isLoading;
  final bool hasLoaded;
  final String? error;

  bool get hasMore => nextCursor != null;

  List<ActivityItem> get recent => items.take(3).toList();

  List<ActivityItem> get people {
    final seen = <String>{};
    return [
      for (final item in items)
        if (item.isWithPerson && seen.add(item.handle!)) item,
    ];
  }

  List<ActivityItem> withPerson(String handle) =>
      items.where((item) => item.isWithPerson && item.handle == handle).toList().reversed.toList();

  ActivityState copyWith({
    List<ActivityItem>? items,
    String? Function()? nextCursor,
    bool? isLoading,
    bool? hasLoaded,
    String? error,
  }) => ActivityState(
    items: items ?? this.items,
    nextCursor: nextCursor == null ? this.nextCursor : nextCursor(),
    isLoading: isLoading ?? this.isLoading,
    hasLoaded: hasLoaded ?? this.hasLoaded,
    error: error,
  );

  @override
  List<Object?> get props => [items, nextCursor, isLoading, hasLoaded, error];
}

final class ActivityCubit extends Cubit<ActivityState> {
  ActivityCubit(this._activity) : super(const ActivityState());

  final ActivityRepository _activity;

  Future<void> refresh() async {
    emit(state.copyWith(isLoading: true));
    final page = await _activity.page();
    page.fold(
      (failure) => emit(state.copyWith(isLoading: false, hasLoaded: true, error: failure.message)),
      (page) =>
          emit(state.copyWith(items: page.items, nextCursor: () => page.nextCursor, isLoading: false, hasLoaded: true)),
    );
  }

  Future<void> loadMore() async {
    final cursor = state.nextCursor;
    if (cursor == null || state.isLoading) return;
    emit(state.copyWith(isLoading: true));
    final page = await _activity.page(cursor: cursor);
    page.fold(
      (failure) => emit(state.copyWith(isLoading: false, error: failure.message)),
      (page) => emit(
        state.copyWith(items: [...state.items, ...page.items], nextCursor: () => page.nextCursor, isLoading: false),
      ),
    );
  }
}
