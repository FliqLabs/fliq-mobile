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
  /// the picker. Throws [GoogleSignInFailed] for anything else.
  Future<String?> idToken();
}

final class DeviceGoogleSignIn implements GoogleSignInGateway {
  DeviceGoogleSignIn({this.serverClientId = Env.googleServerClientId});

  final String serverClientId;
  Future<void>? _ready;

  @override
  bool get isConfigured => serverClientId.isNotEmpty;

  @override
  Future<String?> idToken() async {
    try {
      await (_ready ??= GoogleSignIn.instance.initialize(serverClientId: serverClientId));
    } catch (error) {
      _ready = null;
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
