import '../../../../core/error/guard.dart';
import '../../../../core/error/result.dart';
import '../../../identity/domain/entities/kyc.dart';
import '../../domain/entities/bank_top_up.dart';
import '../../domain/repositories/top_up_repository.dart';
import '../datasources/top_up_remote_data_source.dart';

final class TopUpRepositoryImpl implements TopUpRepository {
  const TopUpRepositoryImpl(this._remote);

  final TopUpRemoteDataSource _remote;

  @override
  Future<Result<BankTopUp>> create(int naira, {Kyc? kyc}) => guard(() => _remote.create(naira, kyc));

  @override
  Future<Result<BankTopUp>> status(String id) => guard(() => _remote.status(id));

  @override
  Future<Result<KycStatus>> kycStatus() => guard(_remote.kycStatus);

  @override
  Future<Result<void>> saveKyc(Kyc kyc) => guard(() => _remote.saveKyc(kyc));
}
