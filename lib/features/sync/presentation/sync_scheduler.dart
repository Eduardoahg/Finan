import 'dart:async';

import '../../../core/logging/app_logger.dart';
import '../../../core/sync/sync_report.dart';

/// Decides when the sync engine of one session runs (spec §5.3.6).
///
/// A cycle runs when the scheduler starts in the foreground, when the app
/// comes back to the foreground, 3 s after the last local change to a synced
/// table, 5 min after the previous cycle while in the foreground, and when
/// the connection comes back. Nothing runs in the background: [pause] drops
/// every timer, including a pending debounce. After a failed cycle (any
/// [SyncFailure], also `unexpected`) the next try waits 5 s, 10 s, 20 s… up to
/// 5 min; a successful cycle resets the wait. One cycle at a time.
///
/// Built per signed-in account: on an account switch the old scheduler is
/// [dispose]d, its timers stop and the result of a cycle still in flight is
/// dropped (its engine only ever writes to the old account's database).
class SyncScheduler {
  SyncScheduler({
    required this._sync,
    required this._pendingCount,
    required this._localChanges,
    this._foreground = true,
    this._onReport,
    this.debounce = const Duration(seconds: 3),
    this.period = const Duration(minutes: 5),
    this.backoffBase = const Duration(seconds: 5),
    this.backoffMax = const Duration(minutes: 5),
  });

  final Future<SyncReport> Function() _sync;
  final Future<int> Function() _pendingCount;
  final Stream<void> _localChanges;
  final void Function(SyncReport report)? _onReport;

  final Duration debounce;
  final Duration period;
  final Duration backoffBase;
  final Duration backoffMax;

  bool _foreground;
  bool _online = true;
  bool _started = false;
  bool _disposed = false;
  int _failures = 0;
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
    if (_disposed) return null;
    if (!_first.isCompleted) _first.complete();
    _onReport?.call(report);

    if (!report.completed) {
      _failures++;
      final delay = _backoff(_failures);
      AppLogger.warning(
        'sync cycle failed (${report.failure?.name}); retry in ${delay.inSeconds} s',
      );
      _scheduleNext(delay);
      return report;
    }
    _failures = 0;
    // Changes made while the cycle ran are still pending: upload them soon.
    // Awaiting here also lets the engine's own change events pass while
    // [running] is still true, so they do not start another cycle.
    var pending = 0;
    try {
      pending = await _pendingCount();
    } on Object catch (e, stack) {
      AppLogger.error('sync pending count failed', e, stack);
    }
    if (_disposed) return null;
    _scheduleNext(period);
    if (pending > 0 && _foreground) {
      _debounceTimer?.cancel();
      _debounceTimer = Timer(debounce, () => unawaited(_run()));
    }
    return report;
  }

  void _scheduleNext(Duration delay) {
    _nextTimer?.cancel();
    _nextTimer = _foreground ? Timer(delay, () => unawaited(_run())) : null;
  }

  Duration _backoff(int failures) {
    var delay = backoffBase;
    for (var i = 1; i < failures && delay < backoffMax; i++) {
      delay *= 2;
    }
    return delay > backoffMax ? backoffMax : delay;
  }
}
