abstract final class SignInLink {
  static final _token = RegExp(r'^el_[A-Za-z0-9_-]+$');

  static String? tokenIn(String text) {
    final trimmed = text.trim();
    if (_token.hasMatch(trimmed)) return trimmed;
    final fromQuery = Uri.tryParse(trimmed)?.queryParameters['token'];
    return fromQuery != null && _token.hasMatch(fromQuery) ? fromQuery : null;
  }
}
