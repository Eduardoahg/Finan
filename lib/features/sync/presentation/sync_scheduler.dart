import 'dart:async';

import '../../../core/logging/app_logger.dart';
import '../../../core/sync/pending_row.dart';
import '../../../core/sync/sync_report.dart';

/// Decides when the sync engine of one session runs (spec §5.3.6).
///
/// A cycle runs when the scheduler starts in the foreground, when the app
/// comes back to the foreground, 3 s after the last local change to a synced
/// table, 30 s after the previous cycle while in the foreground (what other
/// devices changed only arrives by asking), and when the connection comes
/// back. Nothing runs in the background: [pause] drops
/// every timer, including a pending debounce. After a failed cycle (any
/// [SyncFailure], also `unexpected`) the next try waits 5 s, 10 s, 20 s… up to
/// 5 min; a successful cycle resets the wait. Rows still pending after a
/// successful cycle are tried again after 3 s, 6 s, 12 s… up to 30 s while
/// they are the same, unedited rows. One cycle at a time.
///
/// Built per signed-in account: on an account switch the old scheduler is
/// [dispose]d, its timers stop and the result of a cycle still in flight is
/// dropped (its engine only ever writes to the old account's database).
class SyncScheduler {
  SyncScheduler({
    required this._sync,
    required this._pendingRows,
    required this._localChanges,
    this._foreground = true,
    this._online = true,
    this._onReport,
    this.debounce = const Duration(seconds: 3),
    this.period = const Duration(seconds: 30),
    this.backoffBase = const Duration(seconds: 5),
    this.backoffMax = const Duration(minutes: 5),
  });

  final Future<SyncReport> Function() _sync;
  final Future<Set<PendingRow>> Function() _pendingRows;
  final Stream<void> _localChanges;

  /// Gets the report of every cycle. After [dispose] only a report that the
  /// account is gone still arrives: the session it ended is what usually
  /// disposed the scheduler.
  final void Function(SyncReport report)? _onReport;

  final Duration debounce;
  final Duration period;
  final Duration backoffBase;
  final Duration backoffMax;

  bool _foreground;
  bool _online;
  bool _started = false;
  bool _disposed = false;
  int _failures = 0;

  /// Rows pending after the last successful cycle, and how many cycles in a
  /// row ended with exactly those: they cannot settle for now.
  Set<PendingRow> _lastPending = const {};
  int _stuckCycles = 0;
  Timer? _debounceTimer;

  /// The periodic tick, or the backoff retry after a failure.
  Timer? _nextTimer;
  StreamSubscription<void>? _changesSub;
  Future<SyncReport?>? _inFlight;
  final _first = Completer<void>();
  final _running = StreamController<bool>.broadcast();

  /// Completes when the first cycle of this scheduler ends, whatever its
  /// outcome. Never completes if the scheduler is disposed before.
  Future<void> get firstCycleDone => _first.future;

  /// Completes when the cycle under way ends, whatever its outcome; at once
  /// when there is none. Never fails.
  Future<void> get settled =>
      _inFlight?.then<void>((_) {}, onError: (_) {}) ?? Future<void>.value();

  /// Whether a cycle is under way.
  bool get running => _inFlight != null;

  /// Emits on every change of [running].
  Stream<bool> watchRunning() => _running.stream;

  /// Starts listening for local changes and, in the foreground, runs the
  /// first cycle.
  void start() {
    if (_started || _disposed) return;
    _started = true;
    _changesSub = _localChanges.listen((_) => _localChange());
    if (_foreground) unawaited(_run());
  }

  /// App hidden or paused: stop every timer.
  void pause() {
    _foreground = false;
    _cancelTimers();
  }

  /// App back in the foreground: run a cycle now.
  void resume() {
    if (_foreground) return;
    _foreground = true;
    if (_started) unawaited(_run());
  }

  /// Server reachability changed. Coming back online runs a cycle now.
  void connectivityChanged(bool online) {
    final cameBack = online && !_online;
    _online = online;
    if (cameBack && _started && _foreground) unawaited(_run());
  }

  /// "Sincronizar ahora": runs a cycle now (or joins the running one).
  /// Null when the scheduler is disposed or in the background.
  Future<SyncReport?> syncNow() => _run();

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _cancelTimers();
    unawaited(_changesSub?.cancel());
    unawaited(_running.close());
  }

  void _cancelTimers() {
    _debounceTimer?.cancel();
    _debounceTimer = null;
    _nextTimer?.cancel();
    _nextTimer = null;
  }

  void _localChange() {
    // Writes during a cycle are mostly the engine's own; changes the user
    // made meanwhile are caught by the pending check at the end of it.
    if (_disposed || !_foreground || running) return;
    _debounceTimer?.cancel();
    _debounceTimer = Timer(debounce, () => unawaited(_run()));
  }

  Future<SyncReport?> _run() {
    if (_disposed || !_foreground) return Future<SyncReport?>.value();
    return _inFlight ??= _cycle().whenComplete(() {
      _inFlight = null;
      if (!_disposed) _running.add(false);
    });
  }

  Future<SyncReport?> _cycle() async {
    _cancelTimers();
    _running.add(true);
    SyncReport report;
    try {
      report = await _sync();
    } on Object catch (e, stack) {
      AppLogger.error('sync cycle threw', e, stack);
      report = const SyncReport(
        pushed: 0,
        pulled: 0,
        rejected: 0,
        completed: false,
        failure: SyncFailure.unexpected,
      );
    }
    if (_disposed) {
      if (report.accountGone) _onReport?.call(report);
      return null;
    }
    if (!_first.isCompleted) _first.complete();
    _onReport?.call(report);
    // Handling the report may have ended the session.
    if (_disposed) return null;

    if (!report.completed) {
      _failures++;
      final delay = _growing(backoffBase, _failures - 1, backoffMax);
      AppLogger.warning(
        'sync cycle failed (${report.failure?.name}); retry in ${delay.inSeconds} s',
      );
      _scheduleNext(delay);
      return report;
    }
    _failures = 0;
    // Changes made while the cycle ran are still pending: upload them soon.
    // The engine also leaves rows it cannot settle yet; the same rows with
    // the same stamps mean only those are left. (Change events cannot tell:
    // the engine's own statements raise them in every cycle.)
    // Awaiting here also lets the engine's own change events pass while
    // [running] is still true, so they do not start another cycle.
    var pending = const <PendingRow>{};
    try {
      pending = await _pendingRows();
    } on Object catch (e, stack) {
      AppLogger.error('reading the pending rows failed', e, stack);
    }
    if (_disposed) return null;
    final same =
        pending.isNotEmpty &&
        pending.length == _lastPending.length &&
        pending.containsAll(_lastPending);
    _stuckCycles = same ? _stuckCycles + 1 : 0;
    _lastPending = pending;
    _scheduleNext(pending.isNotEmpty ? _growing(debounce, _stuckCycles, period) : period);
    return report;
  }

  void _scheduleNext(Duration delay) {
    _nextTimer?.cancel();
    _nextTimer = _foreground ? Timer(delay, () => unawaited(_run())) : null;
  }

  /// [base] doubled [times] times, at most [max].
  static Duration _growing(Duration base, int times, Duration max) {
    var delay = base;
    for (var i = 0; i < times && delay < max; i++) {
      delay *= 2;
    }
    return delay > max ? max : delay;
  }
}
