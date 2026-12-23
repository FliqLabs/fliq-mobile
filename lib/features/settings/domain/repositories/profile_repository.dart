import '../../../../core/error/result.dart';
import '../../../auth/domain/entities/user.dart';
import '../entities/live_rate.dart';
import '../entities/notification_settings.dart';

abstract interface class ProfileRepository {
  Future<Result<User>> removePhoto();

  Future<Result<NotificationSettings>> notificationSettings();

  Future<Result<NotificationSettings>> saveNotificationSettings(NotificationSettings settings);

  Future<Result<LiveRate>> rate(String currency);
}
