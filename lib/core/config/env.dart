abstract final class Env {
  static const apiBaseUrl = String.fromEnvironment(
    'FLIQ_API_BASE_URL',
    defaultValue: 'https://api-mainnet-64d65ef4.up.railway.app/v1',
  );

  static const requestTimeout = Duration(seconds: 20);
}
