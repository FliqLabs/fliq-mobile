import '../../../../core/network/api_client.dart';
import '../../domain/entities/referral.dart';

/// `GET /referrals`, `PUT /referrals/inviter` and `GET /referrals/{code}`.
final class ReferralRemoteDataSource {
  const ReferralRemoteDataSource(this._api);

  final ApiClient _api;

  Future<ReferralOverview> overview() async => ReferralOverview.fromJson(await _api.get('/referrals'));

  Future<ReferralJoined> setInviter(String code) async =>
      ReferralJoined.fromJson(await _api.put('/referrals/inviter', body: {'code': code}));

  Future<ReferralJoined> lookup(String code) async =>
      ReferralJoined.fromJson(await _api.get('/referrals/${Uri.encodeComponent(code)}', auth: false));
}
