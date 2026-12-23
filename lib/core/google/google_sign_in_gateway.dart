import 'package:google_sign_in/google_sign_in.dart';

import '../config/env.dart';

/// Google could not sign the person in, for a reason other than them closing the account picker.
final class GoogleSignInFailed implements Exception {
  const GoogleSignInFailed(this.reason);

  final String reason;

  @override
  String toString() => 'GoogleSignInFailed($reason)';
}

abstract interface class GoogleSignInGateway {
  /// False on a build made without `--dart-define=GOOGLE_SERVER_CLIENT_ID=...`.
  bool get isConfigured;

  /// Shows Google's account picker and returns the ID token for the chosen account, or null when the person closed
  /// the picker. The token carries [nonce], which binds it to this phone's key. Throws [GoogleSignInFailed] for
  /// anything else.
  Future<String?> idToken({required String nonce});
}

final class DeviceGoogleSignIn implements GoogleSignInGateway {
  DeviceGoogleSignIn({this.serverClientId = Env.googleServerClientId});

  final String serverClientId;
  Future<void>? _ready;
  String? _readyNonce;

  @override
  bool get isConfigured => serverClientId.isNotEmpty;

  @override
  Future<String?> idToken({required String nonce}) async {
    // The nonce goes in at initialise time, so a different one (a new key) starts over.
    if (_readyNonce != nonce) {
      _ready = null;
      _readyNonce = nonce;
    }
    try {
      await (_ready ??= GoogleSignIn.instance.initialize(serverClientId: serverClientId, nonce: nonce));
    } catch (error) {
      _ready = null;
      _readyNonce = null;
      throw GoogleSignInFailed('initialize: $error');
    }
    try {
      final account = await GoogleSignIn.instance.authenticate();
      return account.authentication.idToken ?? (throw const GoogleSignInFailed('no id token'));
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) return null;
      throw GoogleSignInFailed(error.code.name);
    }
  }
}
