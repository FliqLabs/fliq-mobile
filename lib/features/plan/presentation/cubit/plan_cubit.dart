import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/result.dart';
import '../../domain/entities/plan.dart';
import '../../domain/repositories/plan_repository.dart';

final class PlanState extends Equatable {
  const PlanState({this.overview});

  /// Nil until read, or when the account has no plan yet.
  final PlanOverview? overview;

  /// The server is handing out covered sends and selling Plus.
  bool get isEnabled => overview?.enabled ?? false;

  bool get isOn => overview?.isOn ?? false;

  @override
  List<Object?> get props => [overview];
}

/// Covered sends, points and fliq Plus, shared by Home, Settings and the send confirm. One for the whole app.
final class PlanCubit extends Cubit<PlanState> {
  PlanCubit(this._plans) : super(const PlanState());

  final PlanRepository _plans;

  /// Null where no plan is provided, such as a screen hosted on its own in a test.
  static PlanCubit? maybeOf(BuildContext context) {
    try {
      return context.read<PlanCubit>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  Future<void> load() async {
    final plan = await _plans.plan();
    if (isClosed) return;
    if (plan case Ok(:final value)) emit(PlanState(overview: value));
  }

  /// Signing out: the next person starts with nothing.
  void forget() => emit(const PlanState());
}
