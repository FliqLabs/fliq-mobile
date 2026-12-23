import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/result.dart';
import '../../../add_money/domain/repositories/top_up_repository.dart';
import '../../domain/entities/kyc.dart';

/// Whether the identity the naira partner needs is saved, for Home's "Verify to add naira" card. Null until read.
/// As the iPhone's AppEnvironment.kyc: read on Home, set to done once the identity sheet saves.
final class KycCubit extends Cubit<KycStatus?> {
  KycCubit(this._topUps) : super(null);

  final TopUpRepository _topUps;

  /// Null where none is provided, such as a screen hosted on its own in a test.
  static KycCubit? maybeOf(BuildContext context) {
    try {
      return context.read<KycCubit>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  Future<void> load() async {
    final status = await _topUps.kycStatus();
    if (isClosed) return;
    if (status case Ok(:final value)) emit(value);
  }

  Future<Result<void>> save(Kyc kyc) => _topUps.saveKyc(kyc);

  void saved(String _) => emit(KycStatus.done);
}
