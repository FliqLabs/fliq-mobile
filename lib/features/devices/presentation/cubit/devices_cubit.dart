import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/result.dart';
import '../../../../core/passkey/passkey_stamper.dart';
import '../../domain/entities/device_session.dart';
import '../../domain/entities/this_phone.dart';
import '../../domain/repositories/devices_repository.dart';
import '../../domain/services/device_send_signer.dart';

final class DevicesState extends Equatable {
  const DevicesState({this.sessions, this.thisPhone, this.loaded = false, this.isWorking = false, this.message});

  /// Null until read, so the screen never guesses.
  final List<DeviceSession>? sessions;
  final ThisPhone? thisPhone;
  final bool loaded;
  final bool isWorking;
  final String? message;

  DevicesState copyWith({
    List<DeviceSession>? sessions,
    ThisPhone? thisPhone,
    bool? loaded,
    bool? isWorking,
    String? message,
  }) => DevicesState(
    sessions: sessions ?? this.sessions,
    thisPhone: thisPhone ?? this.thisPhone,
    loaded: loaded ?? this.loaded,
    isWorking: isWorking ?? this.isWorking,
    message: message,
  );

  @override
  List<Object?> get props => [sessions, thisPhone, loaded, isWorking, message];
}

/// Settings > Devices and sessions: what can move the money from this phone, and every phone or browser signed in.
final class DevicesCubit extends Cubit<DevicesState> {
  DevicesCubit({required this._signer, required this._devices}) : super(const DevicesState());

  final DeviceSendSigner _signer;
  final DevicesRepository _devices;

  static const notSetUp = "This phone wasn't set up. Nothing changed. Try again.";
  static const notSignedOut = "That device wasn't signed out. Try again.";

  Future<void> load() async {
    final (sessions, thisPhone) = await (_devices.sessions(), _signer.thisPhone()).wait;
    if (isClosed) return;
    emit(
      state.copyWith(
        sessions: switch (sessions) {
          Ok(:final value) => value,
          Err() => null,
        },
        thisPhone: thisPhone,
        loaded: true,
      ),
    );
  }

  /// Approves this phone's key with the passkey, so sends ask for the fingerprint or screen lock only.
  Future<void> setUp() async {
    if (state.isWorking) return;
    emit(state.copyWith(isWorking: true));
    try {
      final active = await _signer.setUp();
      if (isClosed) return;
      emit(state.copyWith(isWorking: false, thisPhone: await _signer.thisPhone(), message: active ? null : notSetUp));
    } on PasskeyCancelled {
      if (!isClosed) emit(state.copyWith(isWorking: false));
    }
  }

  /// Deletes this phone's key. Sends from here ask for the passkey again.
  Future<void> turnOff() async {
    await _signer.turnOff();
    if (!isClosed) emit(state.copyWith(thisPhone: await _signer.thisPhone()));
  }

  Future<void> signOut(DeviceSession session) async {
    if (session.current || state.isWorking) return;
    final before = state.sessions ?? const [];
    emit(state.copyWith(isWorking: true, sessions: before.where((item) => item.id != session.id).toList()));
    final signedOut = await _devices.signOut(session.id);
    if (isClosed) return;
    signedOut.fold(
      (_) => emit(state.copyWith(isWorking: false, sessions: before, message: notSignedOut)),
      (_) => emit(state.copyWith(isWorking: false)),
    );
  }
}
