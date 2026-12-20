/// How long to wait after wrong PINs in a row. Data is never deleted.
abstract final class AttemptPolicy {
  static const int freeAttempts = 5;

  static const List<Duration> _waits = [
    Duration(seconds: 30),
    Duration(minutes: 1),
    Duration(minutes: 5),
    Duration(minutes: 15),
    Duration(hours: 1),
  ];

  /// Wait imposed by the failure number [failures].
  static Duration waitAfter(int failures) {
    if (failures < freeAttempts) return Duration.zero;
    final i = failures - freeAttempts;
    return _waits[i < _waits.length ? i : _waits.length - 1];
  }

  /// Attempts before the first wait.
  static int attemptsLeft(int failures) => failures >= freeAttempts ? 0 : freeAttempts - failures;

  /// What is left of the wait that began at [blockedAtMs]. A clock moved back
  /// to before that moment gives the whole wait again.
  static Duration remaining({
    required int failures,
    required int? blockedAtMs,
    required int nowMs,
  }) {
    final wait = waitAfter(failures);
    if (blockedAtMs == null || wait == Duration.zero) return Duration.zero;
    if (nowMs < blockedAtMs) return wait;
    final left = wait.inMilliseconds - (nowMs - blockedAtMs);
    return left > 0 ? Duration(milliseconds: left) : Duration.zero;
  }
}
