import '../../../../core/network/api_client.dart';
import '../../domain/entities/fliq_person.dart';
import '../../domain/entities/institution.dart';
import '../../domain/entities/saved_bank.dart';
import '../../domain/entities/verified_account.dart';
import '../models/send_models.dart';

final class SendRemoteDataSource {
  const SendRemoteDataSource(this._api);

  final ApiClient _api;

  Future<List<SavedBank>> savedBanks() async => SendModels.items(await _api.get('/recipients'), SendModels.savedBank);

  Future<List<Institution>> institutions() async =>
      SendModels.items(await _api.get('/institutions', query: {'country': 'ng'}), SendModels.institution);

  Future<VerifiedAccount> verify(String bankCode, String number) async =>
      SendModels.verifiedAccount(await _api.post('/accounts/verify', body: {'bank': bankCode, 'number': number}));

  Future<SavedBank> save(VerifiedAccount account) async => SendModels.savedBank(
    await _api.post('/recipients', body: {'bank': account.bankCode, 'number': account.number, 'country': 'ng'}),
  );

  Future<void> markOwn(String recipientId, {required bool own}) =>
      _api.patch('/recipients/$recipientId', body: {'own': own});

  Future<void> remove(String recipientId) => _api.delete('/recipients/$recipientId');

  Future<List<FliqPerson>> recentPeople() async =>
      SendModels.items(await _api.get('/people/recent'), SendModels.person);

  Future<List<FliqPerson>> findPeople(String query) async =>
      SendModels.items(await _api.get('/people/find', query: {'q': query}), SendModels.match);

  Future<FliqPerson> person(String handle) async => SendModels.person(await _api.get('/people/$handle'));
}
