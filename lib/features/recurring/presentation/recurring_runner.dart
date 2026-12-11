import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/logging/app_logger.dart';
import '../../accounts/providers.dart';
import '../../goals/providers.dart';
import '../../loans/providers.dart';
import '../../savings/providers.dart';
import '../providers.dart';

/// Runs the recurring-transactions generator and resyncs loan, card, goal
/// and certificate notices on startup and every time the app returns to the foreground. Renders [child] untouched and shows no UI.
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
    if (_running || !mounted) return;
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
      await ref.read(loanNoticeSyncProvider).sync();
      await ref.read(savingsNoticeSyncProvider).sync();
      _running = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Any loan create/update/delete or payment changes these streams.
    ref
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
