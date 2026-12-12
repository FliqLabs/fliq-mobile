import 'package:equatable/equatable.dart';

sealed class Failure extends Equatable {
  const Failure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

final class OfflineFailure extends Failure {
  const OfflineFailure() : super("You're offline. Check your connection and try again.");
}

final class SignedOutFailure extends Failure {
  const SignedOutFailure() : super('Your session ended. Sign in again.');
}

final class ServerFailure extends Failure {
  const ServerFailure(super.message, {required this.status, this.code});

  final int status;
  final String? code;

  @override
  List<Object?> get props => [message, status, code];
}
