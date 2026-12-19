import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/network/idempotency_key.dart';
import '../../../pay/domain/entities/dollar_amount.dart';
import '../../domain/entities/payment_request.dart';
import '../../domain/repositories/request_repository.dart';

enum RequestStage { asking, creating, link }

final class RequestFlowState extends Equatable {
  const RequestFlowState({
    this.stage = RequestStage.asking,
    this.amount = '',
    this.note = '',
    this.request,
    this.error,
    this.isCancelling = false,
  });

  static const maxNote = 120;
  static const _keep = Object();

  final RequestStage stage;

  /// The amount as typed, such as "25" or "12.5".
  final String amount;
  final String note;
  final PaymentRequest? request;
  final String? error;
  final bool isCancelling;

  int get cents => DollarAmount.cents(amount);

  bool get canCreate => cents > 0 && stage == RequestStage.asking;

  RequestFlowState copyWith({
    RequestStage? stage,
    String? amount,
    String? note,
    Object? request = _keep,
    Object? error = _keep,
    bool? isCancelling,
  }) => RequestFlowState(
    stage: stage ?? this.stage,
    amount: amount ?? this.amount,
    note: note ?? this.note,
    request: identical(request, _keep) ? this.request : request as PaymentRequest?,
    error: identical(error, _keep) ? this.error : error as String?,
    isCancelling: isCancelling ?? this.isCancelling,
  );

  @override
  List<Object?> get props => [stage, amount, note, request, error, isCancelling];
}

/// Request: type dollars and a note, get a link anyone can pay from any chain, then watch for the payment.
final class RequestCubit extends Cubit<RequestFlowState> {
  RequestCubit(
    this._requests, {
    PaymentRequest? opened,
    this.pollEvery = const Duration(seconds: 4),
    String Function()? newKey,
  }) : _newKey = newKey ?? newIdempotencyKey,
       super(opened == null ? const RequestFlowState() : RequestFlowState(stage: RequestStage.link, request: opened)) {
    _key = _newKey();
    if (opened?.isOpen ?? false) _watch();
  }

  final RequestRepository _requests;
  final Duration pollEvery;
  final String Function() _newKey;
  late String _key;
  Timer? _poll;

  void amountChanged(String typed) {
    if (state.stage != RequestStage.asking) return;
    final next = typed.isEmpty ? '' : DollarAmount.typed(typed, previous: state.amount);
    if (next == state.amount) return;
    _key = _newKey();
    emit(state.copyWith(amount: next, error: null));
  }

  void noteChanged(String note) {
    if (state.stage != RequestStage.asking) return;
    final next = note.length > RequestFlowState.maxNote ? note.substring(0, RequestFlowState.maxNote) : note;
    if (next == state.note) return;
    _key = _newKey();
    emit(state.copyWith(note: next));
  }

  /// A retry after a failure sends the same key, so a link the server already made is handed back, never doubled.
  Future<void> create() async {
    if (!state.canCreate) return;
    emit(state.copyWith(stage: RequestStage.creating, error: null));
    final result = await _requests.create(cents: state.cents, note: state.note.trim(), idempotencyKey: _key);
    if (isClosed) return;
    result.fold((failure) => emit(state.copyWith(stage: RequestStage.asking, error: _problem(failure))), (request) {
      emit(state.copyWith(stage: RequestStage.link, request: request));
      _watch();
    });
  }

  static String _problem(Failure failure) => switch (failure) {
    ServerFailure(status: 400, :final message) => message,
    OfflineFailure(:final message) => message,
    _ => "The link didn't get made. Try again in a moment.",
  };

  void _watch() {
    _poll?.cancel();
    _poll = Timer.periodic(pollEvery, (_) => unawaited(refresh()));
  }

  /// Reads the request until it is paid or cancelled.
  Future<void> refresh() async {
    final current = state.request;
    if (current == null || !current.isOpen) return _poll?.cancel();
    final result = await _requests.request(current.requestId);
    if (isClosed) return;
    result.fold((_) {}, (next) {
      if (state.request?.requestId != next.requestId || !(state.request?.isOpen ?? false)) return;
      emit(state.copyWith(request: next));
      if (!next.isOpen) _poll?.cancel();
    });
  }

  Future<void> cancel() async {
    final current = state.request;
    if (current == null || !current.isOpen || state.isCancelling) return;
    emit(state.copyWith(isCancelling: true, error: null));
    final result = await _requests.cancel(current.requestId);
    if (isClosed) return;
    await result.fold(
      (failure) async {
        // 409: it was paid or cancelled a moment ago. Show what it is now.
        if (failure case ServerFailure(status: 409)) {
          emit(state.copyWith(isCancelling: false));
          return refresh();
        }
        emit(state.copyWith(isCancelling: false, error: "The request didn't cancel. Try again in a moment."));
      },
      (cancelled) async {
        _poll?.cancel();
        emit(state.copyWith(isCancelling: false, request: cancelled));
      },
    );
  }

  @override
  Future<void> close() {
    _poll?.cancel();
    return super.close();
  }
}
