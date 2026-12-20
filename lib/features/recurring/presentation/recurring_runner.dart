import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/logging/app_logger.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/dates.dart';
import '../../accounts/providers.dart';
import '../../goals/providers.dart';
import '../../loans/domain/loan_repository.dart';
import '../../loans/providers.dart';
import '../../savings/providers.dart';
import '../../sync/providers.dart';
import '../providers.dart';

/// Runs the recurring-transactions generator and resyncs loan, card, goal
/// and certificate notices on startup and every time the app returns to the
/// foreground; cancels the notices of an account whose session ends. Renders
/// [child] untouched and shows no UI.
///
/// With cloud on, nothing runs until the account database is prepared and
/// the session's first sync cycle has finished ([firstPullDoneProvider]), so
/// the generator sees the occurrences other devices already posted. Coming
/// back to the foreground starts another cycle, and it waits for that one
/// too, at most [syncWait]: without a connection it must still generate.
class RecurringRunner extends ConsumerStatefulWidget {
  const RecurringRunner({required this.child, super.key});

  static const Duration syncWait = Duration(seconds: 30);

  final Widget child;

  @override
  ConsumerState<RecurringRunner> createState() => _RecurringRunnerState();
}

class _RecurringRunnerState extends ConsumerState<RecurringRunner> with WidgetsBindingObserver {
  bool _running = false;
  bool _again = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _runAfterSync();
  }

  Future<void> _runAfterSync() async {
    // Every lifecycle observer runs first, so `SyncRunner` has started the
    // cycle of this resume.
    await Future<void>.value();
    if (!mounted) return;
    await ref
        .read(syncSchedulerProvider)
        ?.settled
        .timeout(RecurringRunner.syncWait, onTimeout: () {});
    await _run();
  }

  /// Calls that arrive while a run is in flight become one more run after
  /// it: they may come from a sync cycle (or a session) it did not see.
  Future<void> _run() async {
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    try {
      do {
        _again = false;
        if (!mounted || !ref.read(firstPullDoneProvider)) return;
        await _runOnce();
      } while (_again);
    } on Object catch (e, st) {
      AppLogger.error('recurring run failed', e, st);
    } finally {
      _running = false;
    }
  }

  Future<void> _runOnce() async {
    // Taken now: the session may end while this runs, and the rest of the run
    // must not move to the database of the next one.
    final recurring = ref.read(recurringRepositoryProvider);
    final loans = ref.read(loanRepositoryProvider);
    final loanNotices = ref.read(loanNoticeSyncProvider);
    final savingsNotices = ref.read(savingsNoticeSyncProvider);
    final today = LocalDates.format(ref.read(clockProvider).now());
    try {
      final report = await recurring.runGenerator();
      AppLogger.debug(
        'recurring run: posted=${report.posted} blocked=${report.blocked} expired=${report.expired}',
      );
    } on Object catch (e, st) {
      AppLogger.error('recurring generator failed', e, st);
      // The generator syncs notices itself on success; do it here so the
      // hub is not held back waiting for the recurring source.
      await recurring.syncNotices();
    } finally {
      await _topUpInterestOnly(loans, today);
      await loanNotices.sync();
      await savingsNotices.sync();
    }
  }

  /// Open-ended (interest-only) loans get their next installments created
  /// before the notices are built from them.
  Future<void> _topUpInterestOnly(LoanRepository loans, String today) async {
    try {
      await loans.ensureInterestOnlyInstallments(today: today);
    } on Object catch (e, st) {
      AppLogger.error('interest-only top-up failed', e, st);
    }
    // Card plan installments that fell due post themselves from the card.
    try {
      await loans.postDueCardPlanInstallments(today: today);
    } on Object catch (e, st) {
      AppLogger.error('card plan auto-post failed', e, st);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Any loan create/update/delete or payment changes these streams.
    ref
      ..listen(noticeSessionEndProvider, (_, _) {})
      ..listen(firstPullDoneProvider, (previous, done) {
        if (done && previous != true) _run();
      })
      ..listen(openInstallmentsProvider, (_, _) => ref.read(loanNoticeSyncProvider).sync())
      ..listen(accountsProvider(), (_, _) {
        ref.read(loanNoticeSyncProvider).sync();
        ref.read(savingsNoticeSyncProvider).sync();
      })
      // Goal progress, status and certificate profiles drive savings notices.
      ..listen(goalsProvider, (_, _) => ref.read(savingsNoticeSyncProvider).sync())
      ..listen(savingsProfilesProvider, (_, _) => ref.read(savingsNoticeSyncProvider).sync());
    return widget.child;
  }
}
