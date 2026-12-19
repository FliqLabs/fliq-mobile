import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../cash_out/domain/entities/cash_out.dart';
import '../../../cash_out/domain/repositories/cash_out_repository.dart';
import '../../domain/entities/activity_item.dart';

final class ActivityDetailState extends Equatable {
  const ActivityDetailState({this.cashOut});

  /// The live cash-out behind a cash-out row, with the bank's reference once it is paid.
  final CashOut? cashOut;

  /// The row as the cash-out stands now, which can be ahead of the list.
  ActivityItem live(ActivityItem item) {
    final stage = cashOut?.stage;
    if (stage == null || item.kind != ActivityKind.payout) return item;
    final status = switch (stage) {
      CashOutStage.settled => 'paid',
      CashOutStage.refunded => 'refunded',
      CashOutStage.failed => 'failed',
      CashOutStage.expired => 'expired',
      _ => 'pending',
    };
    return status == item.status ? item : item.withStatus(status);
  }

  @override
  List<Object?> get props => [cashOut];
}

/// The detail of one cash-out row: reads the cash-out for the bank's reference, the proof on the receipt, and
/// follows it while it is on its way, as the cash-out's own tracking does.
final class ActivityDetailCubit extends Cubit<ActivityDetailState> {
  ActivityDetailCubit(this._cashOuts, {this.pollEvery = const Duration(seconds: 3)})
    : super(const ActivityDetailState());

  final CashOutRepository _cashOuts;
  final Duration pollEvery;
  Timer? _poll;

  Future<void> watch(ActivityItem item) async {
    if (item.kind != ActivityKind.payout || item.reason == 'not_started') return;
    final result = await _cashOuts.cashOut(item.refId);
    if (isClosed) return;
    result.fold((_) {}, (cashOut) => emit(ActivityDetailState(cashOut: cashOut)));
    final stage = state.cashOut?.stage;
    if (stage != null && !stage.isFinal) {
      _poll = Timer(pollEvery, () => unawaited(watch(item)));
    }
  }

  @override
  Future<void> close() {
    _poll?.cancel();
    return super.close();
  }
}
