/// The name people see. The server names accounts like `ada.fliqaccount.near`; nobody on fliq ever sees that, only
/// `ada`. A bare 64-character hex account (no name claimed) is shortened to `c1df22…f924`.
abstract final class FliqHandle {
  static String of(String account) {
    if (account.length == 64 && RegExp(r'^[0-9a-fA-F]+$').hasMatch(account)) {
      return '${account.substring(0, 6)}…${account.substring(60)}';
    }
    final dot = account.indexOf('.');
    return dot <= 0 ? account : account.substring(0, dot);
  }

  static String? orNull(String? account) => account == null || account.isEmpty ? null : of(account);
}
