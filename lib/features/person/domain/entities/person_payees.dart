import '../../../activity/domain/entities/activity_item.dart';
import '../../../pay/domain/entities/payee.dart';

abstract final class PersonPayees {
  static PersonPayee? from(ActivityItem item) => item.isWithPerson
      ? PersonPayee(handle: item.handle!, displayName: item.partyName, photoUrl: item.photoUrl)
      : null;
}
