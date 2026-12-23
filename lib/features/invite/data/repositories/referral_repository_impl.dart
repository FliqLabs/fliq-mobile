import '../../../../core/error/guard.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/referral.dart';
import '../../domain/repositories/referral_repository.dart';
import '../datasources/referral_remote_data_source.dart';

final class ReferralRepositoryImpl implements ReferralRepository {
  const ReferralRepositoryImpl(this._remote);

  final ReferralRemoteDataSource _remote;

  @override
  Future<Result<ReferralOverview>> overview() => guard(_remote.overview);

  @override
  Future<Result<ReferralJoined>> setInviter(String code) => guard(() => _remote.setInviter(code));

  @override
  Future<Result<ReferralJoined>> lookup(String code) => guard(() => _remote.lookup(code));
}
