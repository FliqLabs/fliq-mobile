import '../../../../core/format/fliq_handle.dart';
import '../../domain/entities/user.dart';

extension UserModel on User {
  static User fromJson(Map<String, dynamic> json) => User(
    id: json['user_id'] as String,
    // The handle only: the account under the hood is never shown.
    fliqName: FliqHandle.orNull(json['near_account'] as String?),
    displayName: json['display_name'] as String?,
    photoUrl: json['photo_url'] as String?,
    homeCurrency: json['home_currency'] as String? ?? 'NGN',
    verified: json['verified'] as bool? ?? false,
  );
}
