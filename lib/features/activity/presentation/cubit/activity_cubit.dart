import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../send/domain/entities/institution.dart';
import '../../../send/domain/repositories/recipients_repository.dart';
import '../../domain/entities/activity_item.dart';
import '../../domain/entities/activity_line.dart';
import '../../domain/repositories/activity_repository.dart';

final class ActivityState extends Equatable {
  const ActivityState({
    this.items = const [],
    this.nextCursor,
    this.isLoading = false,
    this.hasLoaded = false,
    this.error,
    this.institutions = const {},
  });

  factory ActivityState.from(ActivityPage? page) => page == null
      ? const ActivityState()
      : ActivityState(items: page.items, nextCursor: page.nextCursor, hasLoaded: true);

  final List<ActivityItem> items;
  final String? nextCursor;
  final bool isLoading;

  /// False only before the first history is read, when nothing was kept from last time. Activity shows the shape
  /// of a list then, not "Nothing yet".
  final bool hasLoaded;
  final String? error;

  /// Bank and mobile money names and logos by code, so a cash-out row can say "Access Bank" and show its logo.
  final Map<String, Institution> institutions;

  bool get hasMore => nextCursor != null;

  List<ActivityLine> get lines => [for (final item in items) line(item)];

  ActivityLine line(ActivityItem item, {String? bankReference}) =>
      ActivityLine.of(item, institutions: institutions, bankReference: bankReference);

  ActivityItem? item(String id) => items.where((item) => item.id == id).firstOrNull;

  /// Home's Recent card: the newest four that finished. Money on its way gets its own card.
  List<ActivityLine> get recent => lines.where((line) => !line.isMoving).take(4).toList();

  /// Home's live cards: up to two that are still on their way.
  List<ActivityLine> get moving => lines.where((line) => line.isMoving).take(2).toList();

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
    Map<String, Institution>? institutions,
  }) => ActivityState(
    items: items ?? this.items,
    nextCursor: nextCursor == null ? this.nextCursor : nextCursor(),
    isLoading: isLoading ?? this.isLoading,
    hasLoaded: hasLoaded ?? this.hasLoaded,
    error: error,
    institutions: institutions ?? this.institutions,
  );

  @override
  List<Object?> get props => [items, nextCursor, isLoading, hasLoaded, error, institutions];
}

/// Everything that moved money, newest first. It opens on the last history read, from this session or the one
/// before, so no screen waits on the network. While something is on its way it reads again every few seconds, so a
/// row turns from Sending to Paid on its own.
final class ActivityCubit extends Cubit<ActivityState> {
  ActivityCubit(this._activity, {this._recipients, this.pollEvery = const Duration(seconds: 5)})
    : super(ActivityState.from(_activity.last));

  /// A row older than this that still says pending is not followed any more.
  static const followFor = Duration(days: 1);

  final ActivityRepository _activity;
  final RecipientsRepository? _recipients;
  final Duration pollEvery;
  Timer? _poll;

  Future<void> refresh() async {
    _poll?.cancel();
    if (!state.hasLoaded) {
      final remembered = await _activity.remembered();
      if (isClosed) return;
      if (remembered != null && state.items.isEmpty) {
        emit(state.copyWith(items: remembered.items, nextCursor: () => remembered.nextCursor, hasLoaded: true));
      }
    }
    emit(state.copyWith(isLoading: true));
    final names = _institutions();
    final page = await _activity.page();
    if (isClosed) return;
    page.fold(
      (failure) => emit(state.copyWith(isLoading: false, hasLoaded: true, error: failure.message)),
      (page) =>
          emit(state.copyWith(items: page.items, nextCursor: () => page.nextCursor, isLoading: false, hasLoaded: true)),
    );
    await names;
    _follow();
  }

  Future<void> loadMore() async {
    final cursor = state.nextCursor;
    if (cursor == null || state.isLoading) return;
    emit(state.copyWith(isLoading: true));
    final page = await _activity.page(cursor: cursor);
    if (isClosed) return;
    page.fold(
      (failure) => emit(state.copyWith(isLoading: false, error: failure.message)),
      (page) => emit(
        state.copyWith(items: [...state.items, ...page.items], nextCursor: () => page.nextCursor, isLoading: false),
      ),
    );
  }

  /// The bank names load beside the history, never in front of it.
  Future<void> _institutions() async {
    final recipients = _recipients;
    if (recipients == null || state.institutions.isNotEmpty) return;
    final result = await recipients.institutions();
    if (isClosed) return;
    result.fold((_) {}, (list) {
      if (list.isEmpty) return;
      emit(state.copyWith(institutions: {for (final institution in list) institution.code: institution}));
    });
  }

  void _follow() {
    if (isClosed) return;
    final since = DateTime.now().subtract(followFor);
    if (state.items.any((item) => item.isPending && item.at.isAfter(since))) {
      _poll = Timer(pollEvery, () => unawaited(refresh()));
    }
  }

  @override
  Future<void> close() {
    _poll?.cancel();
    return super.close();
  }
}
