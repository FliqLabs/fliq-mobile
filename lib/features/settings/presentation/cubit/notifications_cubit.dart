import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/result.dart';
import '../../domain/entities/notification_settings.dart';
import '../../domain/repositories/profile_repository.dart';

/// Settings > Notifications. Shows the new-user choices at once, then the server's copy, which wins. Every change
/// goes up in order, one at a time, so a quick on then off never lands on the server as on.
final class NotificationsCubit extends Cubit<NotificationSettings> {
  NotificationsCubit(this._profile) : super(NotificationSettings.newUser);

  final ProfileRepository _profile;
  Future<void> _lastUpload = Future.value();
  int _changes = 0;

  Future<void> load() async {
    final before = _changes;
    final server = await _profile.notificationSettings();
    if (isClosed || _changes != before) return;
    if (server case Ok(:final value)) emit(value);
  }

  Future<void> turn(Notice notice, bool on) async {
    emit(state.turned(notice, on));
    if (notice == Notice.rateAlert && on && state.rateAbove == null) return suggestRate();
    return _upload();
  }

  Future<void> setRate(double above, {String? currency}) async {
    if (above <= 0) return;
    emit(state.withRate(above, currency ?? state.rateCurrency));
    return _upload();
  }

  /// Starts just above today's rate, so the first alert means the rate got better.
  Future<void> suggestRate([String? currency]) async {
    final code = currency ?? state.rateCurrency;
    final today = await _profile.rate(code);
    if (isClosed) return;
    final suggestion = switch (today) {
      Ok(:final value) when value.rate > 0 => NotificationSettings.suggestAbove(value.rate),
      _ => NotificationSettings.fallback(code),
    };
    return setRate(suggestion, currency: code);
  }

  Future<void> _upload() {
    _changes++;
    final snapshot = state;
    final previous = _lastUpload;
    return _lastUpload = () async {
      await previous;
      await _profile.saveNotificationSettings(snapshot);
    }();
  }
}
