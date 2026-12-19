import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/payment_request.dart';
import '../../domain/repositories/request_repository.dart';

enum RequestsLoad { loading, ready, failed }

final class RequestsState extends Equatable {
  const RequestsState({this.load = RequestsLoad.loading, this.items = const []});

  final RequestsLoad load;

  /// Newest first.
  final List<PaymentRequest> items;

  List<PaymentRequest> get open => [
    for (final item in items)
      if (item.isOpen) item,
  ];

  List<PaymentRequest> get finished => [
    for (final item in items)
      if (!item.isOpen) item,
  ];

  @override
  List<Object?> get props => [load, items];
}

/// The requests the user made, open ones first, and what became of the rest.
final class RequestsCubit extends Cubit<RequestsState> {
  RequestsCubit(this._requests) : super(const RequestsState());

  final RequestRepository _requests;

  /// A reload keeps the list on screen; only a first load with nothing to show can fail visibly.
  Future<void> load() async {
    if (state.items.isEmpty) emit(const RequestsState());
    final result = await _requests.list();
    if (isClosed) return;
    result.fold(
      (_) =>
          emit(RequestsState(load: state.items.isEmpty ? RequestsLoad.failed : RequestsLoad.ready, items: state.items)),
      (items) => emit(RequestsState(load: RequestsLoad.ready, items: items)),
    );
  }
}
