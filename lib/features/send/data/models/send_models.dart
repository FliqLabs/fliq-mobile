import '../../../../core/network/api_client.dart';
import '../../domain/entities/fliq_person.dart';
import '../../domain/entities/institution.dart';
import '../../domain/entities/saved_bank.dart';
import '../../domain/entities/verified_account.dart';

abstract final class SendModels {
  static SavedBank savedBank(Json json) {
    final bank = json['bank'] as Json;
    return SavedBank(
      recipientId: json['recipient_id'] as String,
      accountName: json['account_name'] as String,
      bankCode: bank['code'] as String,
      bankName: bank['name'] as String,
      logoKey: bank['logo_key'] as String?,
      last4: json['account_last4'] as String,
      isOwn: json['own'] as bool? ?? false,
      country: json['country'] as String? ?? 'ng',
    );
  }

  static Institution institution(Json json) => Institution(
    code: json['code'] as String,
    name: json['name'] as String,
    logoKey: json['logo_key'] as String?,
    isMobileMoney: json['type'] == 'mobile_money',
  );

  static VerifiedAccount verifiedAccount(Json json) => VerifiedAccount(
    bankCode: json['bank'] as String,
    number: json['number'] as String,
    accountName: json['account_name'] as String,
    bankName: json['institution'] as String,
  );

  static FliqPerson match(Json json) => FliqPerson(
    handle: json['handle'] as String,
    displayName: json['display_name'] as String?,
    photoUrl: json['photo_url'] as String?,
  );

  static FliqPerson person(Json json) => FliqPerson(
    handle: (json['near_account'] as String).split('.').first,
    displayName: json['display_name'] as String?,
    photoUrl: json['photo_url'] as String?,
  );

  static List<T> items<T>(Json json, T Function(Json) read) =>
      (json['items'] as List<dynamic>).cast<Json>().map(read).toList();
}
