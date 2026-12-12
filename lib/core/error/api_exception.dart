import 'failure.dart';

final class ApiException implements Exception {
  const ApiException(this.failure);

  final Failure failure;

  int? get status => switch (failure) {
    ServerFailure(:final status) => status,
    SignedOutFailure() => 401,
    OfflineFailure() => null,
  };

  @override
  String toString() => failure.message;
}
