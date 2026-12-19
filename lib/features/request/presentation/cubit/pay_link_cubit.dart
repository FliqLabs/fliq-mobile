import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../domain/entities/pay_link.dart';
import '../../domain/repositories/request_repository.dart';

sealed class PayLinkState extends Equatable {
  const PayLinkState();

  @override
  List<Object?> get props => [];
}

final class PayLinkChecking extends PayLinkState {
  const PayLinkChecking();
}

/// The request can be paid: Pay fills in its amount.
final class PayLinkReady extends PayLinkState {
  const PayLinkReady(this.request);

  final PublicRequest request;

  @override
  List<Object?> get props => [request];
}

/// The request can't be paid, with the reason to show.
final class PayLinkProblem extends PayLinkState {
  const PayLinkProblem(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

/// Offline or a server fault: Pay is already open on the right person, so the amount can be typed by hand.
final class PayLinkUnchecked extends PayLinkState {
  const PayLinkUnchecked();
}

/// Opening someone's pay link: Pay opens on them straight away, and this reads the request behind it.
final class PayLinkCubit extends Cubit<PayLinkState> {
  PayLinkCubit(this._requests) : super(const PayLinkChecking());

  static const missing = "This payment request doesn't exist. Check the link with the person who sent it.";

  final RequestRepository _requests;

  /// [me] is the signed-in fliq account, so a user opening their own link is told to share it instead.
  Future<void> open(PayLink link, {String? me}) async {
    emit(const PayLinkChecking());
    final result = await _requests.public(link);
    if (isClosed) return;
    result.fold(
      (failure) => emit(
        failure is ServerFailure && failure.status == 404 ? const PayLinkProblem(missing) : const PayLinkUnchecked(),
      ),
      (request) => emit(switch (request.problem(me: me)) {
        final problem? => PayLinkProblem(problem),
        null => PayLinkReady(request),
      }),
    );
  }
}
