import '../../../../core/error/guard.dart';
import '../../../../core/error/result.dart';
import '../../../auth/domain/entities/user.dart';
import '../../domain/entities/fliq_name.dart';
import '../../domain/entities/name_claim.dart';
import '../../domain/repositories/names_repository.dart';
import '../../domain/services/start_key.dart';
import '../datasources/names_remote_data_source.dart';

final class NamesRepositoryImpl implements NamesRepository {
  const NamesRepositoryImpl(this._remote, this._keys);

  final NamesRemoteDataSource _remote;
  final StartKey _keys;

  @override
  Future<Result<bool>> isAvailable(FliqName name) => guard(() => _remote.isAvailable(name));

  @override
  Future<Result<NameClaim>> claim(FliqName name, {required String idempotencyKey}) =>
      guard(() async => _remote.claim(name, idempotencyKey, await _keys.publicKey()));

  @override
  Future<Result<User>> saveProfile({String? displayName, String? occupation}) =>
      guard(() => _remote.saveProfile(displayName: displayName, occupation: occupation));
}
