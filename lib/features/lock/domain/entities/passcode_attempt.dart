/// What came of typing the app passcode on the lock screen.
sealed class PasscodeAttempt {
  const PasscodeAttempt();
}

final class PasscodeUnlocked extends PasscodeAttempt {
  const PasscodeUnlocked();
}

final class PasscodeWrong extends PasscodeAttempt {
  const PasscodeWrong(this.left);

  final int left;
}

final class PasscodeWait extends PasscodeAttempt {
  const PasscodeWait(this.until);

  final DateTime until;
}
