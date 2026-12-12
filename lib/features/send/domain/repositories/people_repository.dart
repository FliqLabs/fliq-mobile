import '../../../../core/error/result.dart';
import '../entities/fliq_person.dart';

abstract interface class PeopleRepository {
  Future<Result<List<FliqPerson>>> recent();
  Future<Result<List<FliqPerson>>> find(String query);
  Future<Result<FliqPerson>> lookup(String handle);
}
