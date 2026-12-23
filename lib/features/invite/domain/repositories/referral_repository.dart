import '../../../../core/error/result.dart';
import '../entities/referral.dart';

abstract interface class ReferralRepository {
  Future<Result<ReferralOverview>> overview();

  /// Says who invited this user. Once, in the first week.
  Future<Result<ReferralJoined>> setInviter(String code);

  /// Who a code belongs to. Needs no session.
  Future<Result<ReferralJoined>> lookup(String code);
}
