import '../../../../core/network/api_client.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../auth/domain/entities/user.dart';
import '../../domain/entities/live_rate.dart';
import '../../domain/entities/notification_settings.dart';

/// What Settings reads and changes on the account: the photo, the notification choices and the live rate.
final class ProfileRemoteDataSource {
  const ProfileRemoteDataSource(this._api);

  final ApiClient _api;

  /// `PATCH /me` with no photo: back to the initial.
  Future<User> removePhoto() async => UserModel.fromJson(await _api.patch('/me', body: {'photo_url': null}));

  Future<NotificationSettings> notificationSettings() async =>
      NotificationSettings.fromJson(await _api.get('/me/notification-settings'));

  Future<NotificationSettings> saveNotificationSettings(NotificationSettings settings) async =>
      NotificationSettings.fromJson(await _api.put('/me/notification-settings', body: settings.toJson()));

  /// Public, like the iPhone's `api.rate(.usdc, currency)`.
  Future<LiveRate> rate(String currency) async =>
      LiveRate.fromJson(await _api.get('/rates/usdc/${currency.toLowerCase()}', auth: false));
}
