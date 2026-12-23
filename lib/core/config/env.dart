abstract final class Env {
  static const apiBaseUrl = String.fromEnvironment(
    'FLIQ_API_BASE_URL',
    defaultValue: 'https://api-mainnet-64d65ef4.up.railway.app/v1',
  );

  /// The Google Cloud *Web* client id, which Google needs to mint an ID token the API can check. Empty, the Google
  /// button says the build is not set up for it instead of crashing.
  static const googleServerClientId = String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID', defaultValue: '');

  static const requestTimeout = Duration(seconds: 20);
}
