import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/logging/app_logger.dart';
import '../providers.dart';

/// Drains captured Android notifications into the review inbox on the first
/// frame (once the local database is ready) and every time the app returns to the foreground. Renders [child]
/// untouched and shows no UI. Inert off Android.
class NotificationRunner extends ConsumerStatefulWidget {
  const NotificationRunner({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<NotificationRunner> createState() => _NotificationRunnerState();
}

class _NotificationRunnerState extends ConsumerState<NotificationRunner>
    with WidgetsBindingObserver {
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
    if (state == AppLifecycleState.resumed) _run();
  }

  Future<void> _run() async {
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    try {
      do {
        _again = false;
        if (!mounted || !ref.read(notificationDrainReadyProvider)) return;
        final ingestor = ref.read(notificationIngestorProvider);
        final n = await ingestor.run();
        if (n > 0) AppLogger.debug('notifications drained: $n');
        // Undecided unreadable text must not outlive its 30 days even when
        // the inbox is never opened. Cheap: two indexed deletes.
        await ref.read(inboxRepositoryProvider).purgeDecided();
      } while (_again);
    } on Object catch (e, st) {
      AppLogger.error('notification drain failed', e, st);
    } finally {
      _running = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Drain as soon as the account database becomes available (login, setup).
    ref.listen(notificationSessionEndProvider, (_, _) {});
    ref.listen(notificationDrainReadyProvider, (previous, ready) {
      if (ready && previous != true) _run();
    });
    return widget.child;
  }
}
