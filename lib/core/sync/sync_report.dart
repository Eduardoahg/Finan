/// Why a sync cycle stopped before the end.
enum SyncFailure {
  /// No connection, timeout or server unavailable: retry later.
  network,

  /// Session missing, expired or refused: the user must sign in again.
  auth,

  /// Anything else (a bug or a local storage error); logged without data.
  unexpected,
}

/// Outcome of one sync cycle.
class SyncReport {
  const SyncReport({
    required this.pushed,
    required this.pulled,
    required this.rejected,
    required this.completed,
    this.stale = 0,
    this.held = 0,
    this.failure,
    this.accountGone = false,
  });

  /// Rows the server accepted in this cycle.
  final int pushed;

  /// Server rows written to the local database in this cycle.
  final int pulled;

  /// Rows the server refused for good in this cycle (`sync_state = 2`).
  final int rejected;

  /// Pushed rows the server dropped as older than its version; the server
  /// version was stored locally instead.
  final int stale;

  /// Pulled rows left waiting for a parent that is not local yet; the next
  /// cycle reads them again.
  final int held;

  /// Whether push and pull both ran to the end.
  final bool completed;

  /// Set when [completed] is false.
  final SyncFailure? failure;

  /// With [SyncFailure.auth]: the server says the account no longer exists.
  final bool accountGone;

  @override
  String toString() =>
      'SyncReport(pushed: $pushed, pulled: $pulled, rejected: $rejected, '
      'stale: $stale, held: $held, completed: $completed, failure: $failure, '
      'accountGone: $accountGone)';
}
