import '../../../../core/error/guard.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/fliq_person.dart';
import '../../domain/repositories/people_repository.dart';
import '../datasources/send_remote_data_source.dart';

final class PeopleRepositoryImpl implements PeopleRepository {
  const PeopleRepositoryImpl(this._remote);

  final SendRemoteDataSource _remote;

  @override
  Future<Result<List<FliqPerson>>> recent() => guard(_remote.recentPeople);

  @override
  Future<Result<List<FliqPerson>>> find(String query) => guard(() => _remote.findPeople(query));

  @override
  Future<Result<FliqPerson>> lookup(String handle) => guard(() => _remote.person(handle));
}
