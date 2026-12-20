/// Time away from the app before it asks for the PIN again.
enum AutoLockDelay {
  immediately(Duration.zero),
  oneMinute(Duration(minutes: 1)),
  fiveMinutes(Duration(minutes: 5)),
  fifteenMinutes(Duration(minutes: 15));

  const AutoLockDelay(this.duration);

  final Duration duration;
}

abstract final class AutoLockPolicy {
  /// Time without keyboard or mouse, with the app in front, before it locks
  /// on Windows and Web.
  static const Duration idle = Duration(minutes: 5);

  /// Also true when the clock went back: the time away is then unknown.
  static bool shouldLock({required int leftAtMs, required int nowMs, required Duration after}) =>
      nowMs < leftAtMs || nowMs - leftAtMs >= after.inMilliseconds;
}
