import '../../../../core/error/result.dart';
import '../../../auth/domain/entities/user.dart';
import '../entities/fliq_name.dart';
import '../entities/name_claim.dart';

abstract interface class NamesRepository {
  Future<Result<bool>> isAvailable(FliqName name);
  Future<Result<NameClaim>> claim(FliqName name, {required String idempotencyKey});
  Future<Result<User>> saveProfile({String? displayName, String? occupation});
}
