import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/logging/app_logger.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/dates.dart';
import '../../accounts/providers.dart';
import '../../goals/providers.dart';
import '../../loans/providers.dart';
import '../../savings/providers.dart';
import '../../sync/providers.dart';
import '../providers.dart';

/// Runs the recurring-transactions generator and resyncs loan, card, goal
/// and certificate notices on startup and every time the app returns to the foreground. Renders [child] untouched and shows no UI.
///
/// With cloud on, nothing runs until the account database is prepared and
/// the session's first sync cycle has finished ([firstPullDoneProvider]), so
/// the generator sees the occurrences other devices already posted.
class RecurringRunner extends ConsumerStatefulWidget {
  const RecurringRunner({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<RecurringRunner> createState() => _RecurringRunnerState();
}

class _RecurringRunnerState extends ConsumerState<RecurringRunner> with WidgetsBindingObserver {
  bool _running = false;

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
    if (state == AppLifecycleState.resumed) _run();
  }

  /// A call that arrives while a run is in flight is dropped, not queued.
  Future<void> _run() async {
    if (_running || !mounted || !ref.read(firstPullDoneProvider)) return;
    _running = true;
    try {
      final report = await ref.read(recurringRepositoryProvider).runGenerator();
      AppLogger.debug(
        'recurring run: posted=${report.posted} blocked=${report.blocked} expired=${report.expired}',
      );
    } on Object catch (e, st) {
      AppLogger.error('recurring generator failed', e, st);
      // The generator syncs notices itself on success; do it here so the
      // hub is not held back waiting for the recurring source.
      await ref.read(recurringRepositoryProvider).syncNotices();
    } finally {
      await _topUpInterestOnly();
      await ref.read(loanNoticeSyncProvider).sync();
      await ref.read(savingsNoticeSyncProvider).sync();
      _running = false;
    }
  }

  /// Open-ended (interest-only) loans get their next installments created
  /// before the notices are built from them.
  Future<void> _topUpInterestOnly() async {
    try {
      final today = LocalDates.format(ref.read(clockProvider).now());
      await ref.read(loanRepositoryProvider).ensureInterestOnlyInstallments(today: today);
    } on Object catch (e, st) {
      AppLogger.error('interest-only top-up failed', e, st);
    }
    // Card plan installments that fell due post themselves from the card.
    try {
      final today = LocalDates.format(ref.read(clockProvider).now());
      await ref.read(loanRepositoryProvider).postDueCardPlanInstallments(today: today);
    } on Object catch (e, st) {
      AppLogger.error('card plan auto-post failed', e, st);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Any loan create/update/delete or payment changes these streams.
    ref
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
