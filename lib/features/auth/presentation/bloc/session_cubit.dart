import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';

sealed class SessionState extends Equatable {
  const SessionState();

  @override
  List<Object?> get props => [];
}

final class SessionUnknown extends SessionState {
  const SessionUnknown();
}

final class SignedOut extends SessionState {
  const SignedOut();
}

final class SignedIn extends SessionState {
  const SignedIn(this.user);

  final User? user;

  @override
  List<Object?> get props => [user];
}

final class SessionCubit extends Cubit<SessionState> {
  SessionCubit(this._auth) : super(const SessionUnknown()) {
    _signedOut = _auth.signedOut.listen((_) => emit(const SignedOut()));
  }

  final AuthRepository _auth;
  late final StreamSubscription<void> _signedOut;

  Future<void> start() async {
    if (!await _auth.hasSession()) return emit(const SignedOut());
    emit(const SignedIn(null));
    final user = await _auth.currentUser();
    user.fold((_) {}, (user) => emit(SignedIn(user)));
  }

  void signedIn(User user) => emit(SignedIn(user));

  Future<void> signOut() async {
    await _auth.signOut();
    emit(const SignedOut());
  }

  @override
  Future<void> close() async {
    await _signedOut.cancel();
    return super.close();
  }
}
