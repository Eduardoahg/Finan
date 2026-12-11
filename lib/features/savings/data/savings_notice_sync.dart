import 'dart:async';

import '../../../core/logging/app_logger.dart';
import '../../../core/notifications/notice_hub.dart';
import '../../../core/utils/clock.dart';
import '../../accounts/domain/account_repository.dart';
import '../../goals/domain/goal_repository.dart';
import '../domain/savings_notice_builder.dart';
import '../domain/savings_repository.dart';

/// Rebuilds the goal and certificate notices from the current data and
/// hands them to the hub, replacing only the [savingsNoticeSource] source.
class SavingsNoticeSync {
  SavingsNoticeSync(
    this._goals,
    this._savings,
    this._accounts,
    this._clock,
    this._hub,
    this._texts,
  );

  final GoalRepository _goals;
  final SavingsRepository _savings;
  final AccountRepository _accounts;
  final Clock _clock;
  final NoticeHub _hub;
  final SavingsNoticeTexts Function() _texts;

  Future<void>? _inFlight;
  bool _again = false;

  /// Never throws; failures are logged only. Runs one at a time: a call
  /// made while one runs schedules a single re-run after it (coalesced), so
  /// the last snapshot read is always the newest. The returned future
  /// completes after that re-run.
  Future<void> sync() {
    final running = _inFlight;
    if (running != null) {
      _again = true;
      return running;
    }
    return _inFlight = _loop();
  }

  Future<void> _loop() async {
    try {
      do {
        _again = false;
        await _syncOnce();
      } while (_again);
    } finally {
      _inFlight = null;
    }
  }

  Future<void> _syncOnce() async {
    try {
      final now = _clock.now();
      final goals = await _firstOf(_goals.watchGoals());
      final profiles = await _firstOf(_savings.watchProfiles());
      final accounts = await _firstOf(_accounts.watchAccounts());
      final byId = {for (final a in accounts) a.account.id: a.account};
      final notices = SavingsNoticeBuilder.build(
        goals: goals,
        certificates: [
          for (final p in profiles)
            if (byId[p.accountId] case final account?) (account, p),
        ],
        now: now,
        texts: _texts(),
      );
      await _hub.update(savingsNoticeSource, notices);
    } on Object catch (error, stackTrace) {
      AppLogger.error('Savings notice sync failed', error, stackTrace);
    }
  }

  /// First event of [stream], without waiting for the cancellation to
  /// finish. `Stream.first` awaits the cancel future, and that of a Drift
  /// single-table `select().watch()` stays pending under the fake clock of
  /// widget tests, which would stall the sync (and `RecurringRunner`).
  static Future<T> _firstOf<T>(Stream<T> stream) {
    final result = Completer<T>();
    StreamSubscription<T>? sub;
    void settle(void Function() complete) {
      if (result.isCompleted) return;
      complete();
      // Null only if the stream emitted during `listen`; cancelled below.
      unawaited(sub?.cancel());
    }

    sub = stream.listen(
      (value) => settle(() => result.complete(value)),
      onError: (Object error, StackTrace stackTrace) =>
          settle(() => result.completeError(error, stackTrace)),
      onDone: () => settle(() => result.completeError(StateError('No element'))),
    );
    if (result.isCompleted) unawaited(sub.cancel());
    return result.future;
  }
}
