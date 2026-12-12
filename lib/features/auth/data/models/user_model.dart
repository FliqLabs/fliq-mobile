import '../../domain/entities/user.dart';

extension UserModel on User {
  static User fromJson(Map<String, dynamic> json) => User(
    id: json['user_id'] as String,
    fliqName: json['near_account'] as String?,
    displayName: json['display_name'] as String?,
    photoUrl: json['photo_url'] as String?,
  );
}
