import 'package:flutter/services.dart';
import 'package:passkeys/authenticator.dart';
import 'package:passkeys/types.dart';

import 'approval.dart';
import 'stamp.dart';

final class PasskeyCancelled implements Exception {
  const PasskeyCancelled();
}

abstract interface class PasskeyStamper {
  Future<String> stamp(Approval approval);
}

final class DevicePasskeyStamper implements PasskeyStamper {
  DevicePasskeyStamper([PasskeyAuthenticator? authenticator])
    : _authenticator = authenticator ?? PasskeyAuthenticator();

  final PasskeyAuthenticator _authenticator;

  @override
  Future<String> stamp(Approval approval) async {
    try {
      final response = await _authenticator.authenticate(
        AuthenticateRequestType(
          relyingPartyId: approval.rpId,
          challenge: Stamp.challenge(approval.body),
          mediation: MediationType.Optional,
          preferImmediatelyAvailableCredentials: false,
          userVerification: 'required',
          allowCredentials: [
            for (final id in approval.credentialIds) CredentialType(type: 'public-key', id: id, transports: const []),
          ],
        ),
      );
      return Stamp.encode(
        authenticatorData: response.authenticatorData,
        clientDataJson: response.clientDataJSON,
        credentialId: response.rawId,
        signature: response.signature,
      );
    } on PasskeyAuthCancelledException {
      throw const PasskeyCancelled();
    } on PlatformException catch (error) {
      if (error.code.toLowerCase().contains('cancel')) throw const PasskeyCancelled();
      rethrow;
    }
  }
}
