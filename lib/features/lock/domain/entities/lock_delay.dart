/// How long fliq can sit in the background before it locks again.
enum LockDelay {
  immediately(Duration.zero, 'Immediately'),
  oneMinute(Duration(minutes: 1), 'After 1 minute'),
  fiveMinutes(Duration(minutes: 5), 'After 5 minutes');

  const LockDelay(this.duration, this.title);

  final Duration duration;
  final String title;

  static LockDelay fromSeconds(int? seconds) =>
      values.where((delay) => delay.duration.inSeconds == seconds).firstOrNull ?? oneMinute;
}
