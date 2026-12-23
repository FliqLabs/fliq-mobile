import 'package:fliq/core/google/google_sign_in_gateway.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

/// Google on the phone: records what it was initialised with and hands back one ID token.
final class _FakeGoogle extends GoogleSignInPlatform with MockPlatformInterfaceMixin {
  final inits = <InitParameters>[];
  Object? authenticateFailure;

  @override
  Future<void> init(InitParameters params) async => inits.add(params);

  @override
  Future<AuthenticationResults> authenticate(AuthenticateParameters params) async {
    if (authenticateFailure case final failure?) throw failure;
    return const AuthenticationResults(
      user: GoogleSignInUserData(email: 'ada@example.com', id: 'g_1'),
      authenticationTokens: AuthenticationTokenData(idToken: 'id.token'),
    );
  }

  @override
  Future<AuthenticationResults?>? attemptLightweightAuthentication(
    AttemptLightweightAuthenticationParameters params,
  ) => null;

  @override
  Future<ClientAuthorizationTokenData?> clientAuthorizationTokensForScopes(
    ClientAuthorizationTokensForScopesParameters params,
  ) async => null;

  @override
  Future<ServerAuthorizationTokenData?> serverAuthorizationTokensForScopes(
    ServerAuthorizationTokensForScopesParameters params,
  ) async => null;

  @override
  Future<void> signOut(SignOutParams params) async {}

  @override
  Future<void> disconnect(DisconnectParams params) async {}

  @override
  bool supportsAuthenticate() => true;

  @override
  bool authorizationRequiresUserInteraction() => false;
}

void main() {
  const nonce = '1663bba492a323085b13895634a3618792c4ec6896f3c34ef3c26396df22ef82';
  late _FakeGoogle platform;

  setUp(() {
    platform = _FakeGoogle();
    GoogleSignInPlatform.instance = platform;
  });

  test('initialises Google with the server client id and the nonce before asking for the token', () async {
    final gateway = DeviceGoogleSignIn(serverClientId: 'web-client-id');

    expect(await gateway.idToken(nonce: nonce), 'id.token');

    expect(platform.inits, hasLength(1));
    expect(platform.inits.single.serverClientId, 'web-client-id');
    expect(platform.inits.single.nonce, nonce);
  });

  test('initialises once for one nonce, again for another', () async {
    final gateway = DeviceGoogleSignIn(serverClientId: 'web-client-id');
    await gateway.idToken(nonce: nonce);
    await gateway.idToken(nonce: nonce);
    await gateway.idToken(nonce: 'other');

    expect(platform.inits.map((init) => init.nonce), [nonce, 'other']);
  });

  test('closing the picker is null, anything else is a failure', () async {
    final gateway = DeviceGoogleSignIn(serverClientId: 'web-client-id');
    platform.authenticateFailure = const GoogleSignInException(code: GoogleSignInExceptionCode.canceled);
    expect(await gateway.idToken(nonce: nonce), isNull);

    platform.authenticateFailure = const GoogleSignInException(code: GoogleSignInExceptionCode.unknownError);
    expect(() => gateway.idToken(nonce: nonce), throwsA(isA<GoogleSignInFailed>()));
  });

  test('a build without a client id is not configured', () {
    expect(DeviceGoogleSignIn(serverClientId: '').isConfigured, isFalse);
    expect(DeviceGoogleSignIn(serverClientId: 'x').isConfigured, isTrue);
  });
}
