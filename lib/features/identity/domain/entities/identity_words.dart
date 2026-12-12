import '../../../../core/error/failure.dart';

abstract final class IdentityWords {
  static const neededFirst = 'Confirm who you are once in Add money, then try again.';

  static bool isNeeded(Failure failure) => failure is ServerFailure && failure.code == 'kyc_required';

  static String message(Failure failure) => isNeeded(failure) ? neededFirst : failure.message;
}
