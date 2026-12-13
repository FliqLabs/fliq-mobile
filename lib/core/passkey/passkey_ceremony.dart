import 'package:flutter/services.dart';
import 'package:passkeys/authenticator.dart';
import 'package:passkeys/types.dart';

import 'passkey_stamper.dart';

final class PasskeyFailed implements Exception {
  const PasskeyFailed(this.reason);

  final String reason;

  @override
  String toString() => reason;
}

final class PasskeyResult {
  const PasskeyResult({required this.credential, required this.credentialId});

  final Map<String, dynamic> credential;
  final String credentialId;
}

abstract interface class PasskeyCeremony {
  Future<PasskeyResult> register(Map<String, dynamic> options);
  Future<PasskeyResult> signIn(Map<String, dynamic> options, {List<String> allowed = const []});
}

final class DevicePasskeyCeremony implements PasskeyCeremony {
  DevicePasskeyCeremony([PasskeyAuthenticator? authenticator])
    : _authenticator = authenticator ?? PasskeyAuthenticator();

  static const relyingParty = 'fliq.cash';

  final PasskeyAuthenticator _authenticator;

  @override
  Future<PasskeyResult> register(Map<String, dynamic> options) => _run(() async {
    final response = await _authenticator.register(RegisterRequestType.fromJson(options));
    return PasskeyResult(credential: response.toJson(), credentialId: response.rawId);
  });

  @override
  Future<PasskeyResult> signIn(Map<String, dynamic> options, {List<String> allowed = const []}) => _run(() async {
    final request = AuthenticateRequestType(
      relyingPartyId: _rpId(options),
      challenge: options['challenge'] as String? ?? '',
      timeout: options['timeout'] as int?,
      userVerification: options['userVerification'] as String? ?? 'required',
      mediation: MediationType.Optional,
      preferImmediatelyAvailableCredentials: false,
      allowCredentials: [for (final id in allowed) CredentialType(type: 'public-key', id: id, transports: const [])],
    );
    final response = await _authenticator.authenticate(request);
    return PasskeyResult(credential: response.toJson(), credentialId: response.rawId);
  });

  static String _rpId(Map<String, dynamic> options) {
    final rp = options['rp'];
    return options['rpId'] as String? ?? (rp is Map ? rp['id'] as String? : null) ?? relyingParty;
  }

  Future<PasskeyResult> _run(Future<PasskeyResult> Function() ceremony) async {
    try {
      return await ceremony();
    } on PasskeyAuthCancelledException {
      throw const PasskeyCancelled();
    } on NoCredentialsAvailableException {
      throw const PasskeyCancelled();
    } on AuthenticatorException catch (error) {
      throw PasskeyFailed(error.runtimeType.toString());
    } on PlatformException catch (error) {
      if (error.code.toLowerCase().contains('cancel')) throw const PasskeyCancelled();
      throw PasskeyFailed(error.code);
    }
  }
}
