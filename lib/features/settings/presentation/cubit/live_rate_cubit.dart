import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/result.dart';
import '../../domain/entities/live_rate.dart';
import '../../domain/repositories/profile_repository.dart';

/// Settings > Live rates: null until the rate arrives.
final class LiveRateCubit extends Cubit<LiveRate?> {
  LiveRateCubit(this._profile) : super(null);

  final ProfileRepository _profile;

  Future<void> load() async {
    final rate = await _profile.rate('NGN');
    if (isClosed) return;
    if (rate case Ok(:final value)) emit(value);
  }
}
