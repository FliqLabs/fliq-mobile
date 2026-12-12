import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/sign_in_link.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';

enum SignInStep { email, linkSent }

final class SignInState extends Equatable {
  const SignInState({this.step = SignInStep.email, this.email = '', this.isBusy = false, this.error, this.user});

  final SignInStep step;
  final String email;
  final bool isBusy;
  final String? error;
  final User? user;

  bool get emailLooksValid {
    final parts = email.trim().split('@');
    return parts.length == 2 && parts.first.isNotEmpty && parts.last.contains('.');
  }

  SignInState copyWith({SignInStep? step, String? email, bool? isBusy, String? error, User? user}) => SignInState(
    step: step ?? this.step,
    email: email ?? this.email,
    isBusy: isBusy ?? this.isBusy,
    error: error,
    user: user ?? this.user,
  );

  @override
  List<Object?> get props => [step, email, isBusy, error, user];
}

final class SignInCubit extends Cubit<SignInState> {
  SignInCubit(this._auth) : super(const SignInState());

  final AuthRepository _auth;

  void emailChanged(String email) => emit(state.copyWith(email: email));

  void changeEmail() => emit(state.copyWith(step: SignInStep.email));

  Future<void> sendLink() async {
    if (!state.emailLooksValid || state.isBusy) return;
    emit(state.copyWith(isBusy: true));
    final sent = await _auth.sendLink(state.email.trim());
    sent.fold(
      (failure) => emit(state.copyWith(isBusy: false, error: failure.message)),
      (_) => emit(state.copyWith(isBusy: false, step: SignInStep.linkSent)),
    );
  }

  Future<void> useLink(String text) async {
    final token = SignInLink.tokenIn(text);
    if (token == null) return emit(state.copyWith(error: "That doesn't look like a fliq sign-in link."));
    emit(state.copyWith(isBusy: true));
    final user = await _auth.verifyLink(token);
    user.fold(
      (failure) => emit(state.copyWith(isBusy: false, error: failure.message)),
      (user) => emit(state.copyWith(isBusy: false, user: user)),
    );
  }
}
