import 'passkey.dart';

/// Where the account's backup stands. On Android the backup is the passkey itself: one that syncs through Google
/// Password Manager reaches a new phone, one that lives only on this phone does not.
enum BackupStatus {
  /// A passkey on the account syncs, so a new phone signed in to the same Google account can move the money.
  backedUp,

  /// Every passkey is tied to this phone. Lose it and nobody can reach the balance.
  notBackedUp;

  static BackupStatus of(List<Passkey> passkeys) =>
      passkeys.any((passkey) => passkey.syncs) ? BackupStatus.backedUp : BackupStatus.notBackedUp;
}
