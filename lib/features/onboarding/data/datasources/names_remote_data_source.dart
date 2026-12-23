import '../../../../core/network/api_client.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../auth/domain/entities/user.dart';
import '../../domain/entities/fliq_name.dart';
import '../../domain/entities/name_claim.dart';

final class NamesRemoteDataSource {
  const NamesRemoteDataSource(this._api);

  final ApiClient _api;

  Future<bool> isAvailable(FliqName name) async =>
      (await _api.get('/names/${Uri.encodeComponent(name.value)}'))['available'] as bool;

  Future<NameClaim> claim(FliqName name, String idempotencyKey, String publicKey) async {
    final json = await _api.post(
      '/me/name',
      body: {'name': name.value, 'public_key': publicKey},
      headers: {'Idempotency-Key': idempotencyKey},
    );
    if (json['status'] == 'pending') return const NameClaimPending();
    return NameClaimed(UserModel.fromJson(json));
  }

  Future<User> saveProfile({String? displayName, String? occupation}) async =>
      UserModel.fromJson(await _api.patch('/me', body: {'display_name': ?displayName, 'occupation': ?occupation}));
}
