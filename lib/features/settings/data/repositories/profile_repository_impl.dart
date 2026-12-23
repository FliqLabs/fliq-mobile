import '../../../../core/error/guard.dart';
import '../../../../core/error/result.dart';
import '../../../auth/domain/entities/user.dart';
import '../../domain/entities/live_rate.dart';
import '../../domain/entities/notification_settings.dart';
import '../../domain/repositories/profile_repository.dart';
import '../datasources/profile_remote_data_source.dart';

final class ProfileRepositoryImpl implements ProfileRepository {
  const ProfileRepositoryImpl(this._remote);

  final ProfileRemoteDataSource _remote;

  @override
  Future<Result<User>> removePhoto() => guard(_remote.removePhoto);

  @override
  Future<Result<NotificationSettings>> notificationSettings() => guard(_remote.notificationSettings);

  @override
  Future<Result<NotificationSettings>> saveNotificationSettings(NotificationSettings settings) =>
      guard(() => _remote.saveNotificationSettings(settings));

  @override
  Future<Result<LiveRate>> rate(String currency) => guard(() => _remote.rate(currency));
}
