import '../../features/recurring/domain/notification_scheduler.dart';
import '../logging/app_logger.dart';

/// Single entry point to the OS scheduler. The scheduler replaces its whole
/// set on each sync, so every source (`recurring`, `loans`, `cards`) hands its
/// list here; the hub keeps the last list per source, merges them, keeps the
/// nearest [maxScheduled] and syncs once. Nothing is synced before the
/// `recurring` source has reported at least once.
///
/// With accounts, each session has its own hub, [retire]d when the session
/// ends, so a list computed for that account can never be scheduled again.
class NoticeHub {
  NoticeHub(this._scheduler);

  /// Upper bound of notices handed to the OS (Android caps alarms per app).
  static const maxScheduled = 64;

  final NotificationScheduler _scheduler;

  /// Source that must report once before the first OS sync. The scheduler
  /// cancels every id missing from a sync, so syncing without it would
  /// cancel the pending recurring notices.
  static const requiredSource = 'recurring';

  final _bySource = <String, List<ScheduledNotice>>{};
  Future<void> _queue = Future<void>.value();
  bool _retired = false;

  /// Replaces only [source]'s notices. Syncs run one at a time, in call
  /// order, and each merges the sources as they are when it runs, so the last
  /// sync always carries every source's latest list. Never throws.
  Future<void> update(String source, List<ScheduledNotice> notices) {
    if (_retired) return _queue;
    _bySource[source] = List.unmodifiable(notices);
    // Held back (kept in memory) until [requiredSource] has reported.
    if (!_bySource.containsKey(requiredSource)) return _queue;
    final run = _queue.then((_) => _syncNow());
    _queue = run;
    return run;
  }

  /// Forgets every list and cancels what the OS has scheduled. Never throws.
  Future<void> clear() async {
    _bySource.clear();
    try {
      await _scheduler.sync(const []);
    } on Object catch (error, stackTrace) {
      AppLogger.error('Notice hub clear failed', error, stackTrace);
    }
  }

  /// Ignores every update from now on, also one already queued.
  void retire() => _retired = true;

  Future<void> _syncNow() async {
    if (_retired) return;
    try {
      final all = [for (final list in _bySource.values) ...list]
        ..sort((a, b) => a.at.compareTo(b.at));
      await _scheduler.sync(all.length > maxScheduled ? all.sublist(0, maxScheduled) : all);
    } on Object catch (error, stackTrace) {
      AppLogger.error('Notice hub sync failed', error, stackTrace);
    }
  }
}
