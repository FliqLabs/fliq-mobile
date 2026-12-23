import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../../core/google/google_account_key.dart';
import '../../../../core/google/google_account_memory.dart';
import '../../../../core/google/google_sign_in_gateway.dart';
import '../../../../core/passkey/passkey_ceremony.dart';
import '../../../../core/passkey/passkey_memory.dart';
import '../../../../core/passkey/passkey_stamper.dart';
import '../../domain/entities/passkey_challenge.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';

enum SignInMethod { passkey, google }

final class WelcomeState extends Equatable {
  const WelcomeState({this.working, this.message, this.user});

  /// The button whose sign-in is under way, so only that one shows a spinner.
  final SignInMethod? working;
  final String? message;
  final User? user;

  bool get isWorking => working != null;

  @override
  List<Object?> get props => [working, message, user];
}

final class WelcomeCubit extends Cubit<WelcomeState> {
  WelcomeCubit({
    required this._auth,
    required this._passkeys,
    required this._memory,
    required this._google,
    required this._googleKey,
    required this._googleMemory,
  }) : super(const WelcomeState());

  static const unreachable = "We couldn't reach fliq. Check your connection and try again.";
  static const couldNotCreate = "We couldn't create your passkey. Try again.";
  static const couldNotSignIn = "We couldn't sign you in with your passkey. Try again.";
  static const couldNotGoogle = "We couldn't sign you in with Google. Try again.";
  static const googleNotSetUp = "Google sign-in isn't set up on this build yet.";

  final AuthRepository _auth;
  final PasskeyCeremony _passkeys;
  final PasskeyMemory _memory;
  final GoogleSignInGateway _google;
  final GoogleAccountKey _googleKey;
  final GoogleAccountMemory _googleMemory;

  Future<void> continueWithPasskey() async {
    if (state.isWorking) return;
    emit(const WelcomeState(working: SignInMethod.passkey));
    final known = await _memory.ids();
    final challenge = await _auth.passkeyChallenge(PasskeyPurpose.login);
    if (challenge case Err()) return _stop(unreachable);
    final login = (challenge as Ok<PasskeyChallenge>).value;

    final PasskeyResult signed;
    try {
      signed = await _signIn(login, known);
    } on PasskeyCancelled {
      if (known.isEmpty) return _create();
      return _stop(null);
    } on PasskeyFailed {
      return _stop(couldNotSignIn);
    }

    final user = await _auth.finishPasskey(PasskeyPurpose.login, login.challengeId, signed.credential);
    switch (user) {
      case Ok(:final value):
        await _memory.remember(signed.credentialId);
        _done(value);
      case Err(failure: ServerFailure(:final status)) when status >= 400 && status < 500:
        await _memory.forget();
        await _create();
      case Err():
        _stop(unreachable);
    }
  }

  /// One tap on a Google account signs in, for people with no passkey and no wish to type an email. The ID token
  /// is bound to this phone's own key, which then guards the dollar account and signs each send: no screen lock
  /// or passkey is ever needed.
  Future<void> continueWithGoogle() async {
    if (state.isWorking) return;
    if (!_google.isConfigured) return _stop(googleNotSetUp);
    emit(const WelcomeState(working: SignInMethod.google));

    final String publicKey;
    final String? idToken;
    try {
      publicKey = await _googleKey.publicKeyHex();
      idToken = await _google.idToken(nonce: GoogleNonce.of(publicKey));
    } on GoogleSignInFailed {
      return _stop(couldNotGoogle);
    } on Exception {
      return _stop(couldNotGoogle);
    }
    if (idToken == null) return _stop(null);

    switch (await _auth.signInWithGoogle(idToken, publicKey: publicKey)) {
      case Ok(:final value):
        await _googleMemory.remember();
        _done(value);
      case Err(failure: ServerFailure(status: 503)):
        _stop(googleNotSetUp);
      case Err(failure: ServerFailure(:final status)) when status >= 400 && status < 500:
        _stop(couldNotGoogle);
      case Err():
        _stop(unreachable);
    }
  }

  Future<PasskeyResult> _signIn(PasskeyChallenge login, List<String> known) async {
    try {
      return await _passkeys.signIn(login.options, allowed: known);
    } on PasskeyFailed {
      if (known.isEmpty) rethrow;
      return _passkeys.signIn(login.options);
    }
  }

  Future<void> _create() async {
    final challenge = await _auth.passkeyChallenge(PasskeyPurpose.register);
    if (challenge case Err()) return _stop(unreachable);
    final register = (challenge as Ok<PasskeyChallenge>).value;
    final PasskeyResult created;
    try {
      created = await _passkeys.register(register.options);
    } on PasskeyCancelled {
      return _stop(null);
    } on PasskeyFailed {
      return _stop(couldNotCreate);
    }
    final user = await _auth.finishPasskey(PasskeyPurpose.register, register.challengeId, created.credential);
    switch (user) {
      case Ok(:final value):
        await _memory.remember(created.credentialId);
        _done(value);
      case Err():
        _stop(unreachable);
    }
  }

  void _stop(String? message) => emit(WelcomeState(message: message));

  void _done(User user) => emit(WelcomeState(user: user));
}
