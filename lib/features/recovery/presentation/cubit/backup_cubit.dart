import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/backup_status.dart';
import '../../domain/entities/passkey.dart';
import '../../domain/repositories/recovery_repository.dart';

final class BackupState extends Equatable {
  const BackupState({this.passkeys, this.loaded = false});

  /// Null until the account's passkeys are read, so the screen never guesses.
  final List<Passkey>? passkeys;
  final bool loaded;

  BackupStatus? get status => switch (passkeys) {
    final passkeys? => BackupStatus.of(passkeys),
    null => null,
  };

  @override
  List<Object?> get props => [passkeys, loaded];
}

final class BackupCubit extends Cubit<BackupState> {
  BackupCubit(this._recovery) : super(const BackupState());

  final RecoveryRepository _recovery;

  Future<void> load() async {
    final passkeys = await _recovery.passkeys();
    if (isClosed) return;
    passkeys.fold(
      // A failed read keeps what was shown: the status never flips on a bad connection.
      (_) => emit(BackupState(passkeys: state.passkeys, loaded: true)),
      (passkeys) => emit(BackupState(passkeys: passkeys, loaded: true)),
    );
  }
}
