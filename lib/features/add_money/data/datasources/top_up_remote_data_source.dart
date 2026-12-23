import 'package:intl/intl.dart';

import '../../../../core/network/api_client.dart';
import '../../../identity/domain/entities/kyc.dart';
import '../../domain/entities/bank_top_up.dart';

/// `POST /topups/bank`, `GET /topups/{id}`, and the identity the naira partner asks for: `GET` and `PUT /kyc`.
final class TopUpRemoteDataSource {
  const TopUpRemoteDataSource(this._api);

  static final _day = DateFormat('yyyy-MM-dd');

  final ApiClient _api;

  Future<BankTopUp> create(int naira, Kyc? kyc) async =>
      _topUp(await _api.post('/topups/bank', body: {'naira': '$naira', if (kyc != null) 'kyc': kycBody(kyc)}));

  Future<BankTopUp> status(String id) async => _topUp(await _api.get('/topups/$id'));

  Future<KycStatus> kycStatus() async => KycStatus.read((await _api.get('/kyc'))['status'] as String?);

  Future<void> saveKyc(Kyc kyc) async => _api.put('/kyc', body: kycBody(kyc));

  static Map<String, String> kycBody(Kyc kyc) => {
    'full_name': kyc.fullName,
    'birth_date': _day.format(kyc.birthDate),
    kyc.document.name: kyc.number,
  };

  BankTopUp _topUp(Json json) => BankTopUp(
    id: json['topup_id'] as String,
    naira: json['naira'] as String,
    usd: json['usd'] as String,
    bankName: json['bank_name'] as String,
    accountNumber: json['account_number'] as String,
    accountName: json['account_name'] as String,
    payBy: DateTime.parse(json['pay_by'] as String),
    state: TopUpState.read(json['state'] as String?),
  );
}
