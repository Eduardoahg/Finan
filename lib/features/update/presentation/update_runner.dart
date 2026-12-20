import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/logging/app_logger.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/dates.dart';
import '../domain/update_info.dart';
import '../providers.dart';
import 'update_dialog.dart';

/// Looks for a new version when the app opens, or comes back on another day,
/// and offers it over whatever page is open. Says nothing if there is none or
/// the check fails. Renders [child] untouched.
class UpdateRunner extends ConsumerStatefulWidget {
  const UpdateRunner({required this.navigatorKey, required this.child, super.key});

  /// Root navigator of the app, which is below this widget.
  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  @override
  ConsumerState<UpdateRunner> createState() => _UpdateRunnerState();
}

class _UpdateRunnerState extends ConsumerState<UpdateRunner> with WidgetsBindingObserver {
  bool _running = false;

  /// Day of the last check that got an answer.
  String? _checkedOn;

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
    if (_running || !mounted || !ref.read(autoUpdateCheckProvider)) return;
    final today = LocalDates.format(ref.read(clockProvider).now());
    if (_checkedOn == today) return;
    _running = true;
    try {
      if (await ref.read(updateSnoozeStoreProvider).read() == today || !mounted) return;
      final result = await ref.read(updateRepositoryProvider).check();
      if (result case Ok(value: final info)) {
        _checkedOn = today;
        if (info != null) await _offer(info);
      }
    } on Object catch (e, st) {
      AppLogger.error('update check failed', e, st);
    } finally {
      _running = false;
    }
  }

  /// Opening the app redirects (sign-in, preparing the account), which takes
  /// the dialog away with the page under it: then it is shown again.
  Future<void> _offer(UpdateInfo info) async {
    var answered = false;
    while (!answered) {
      final context = widget.navigatorKey.currentContext;
      if (!mounted || context == null || !context.mounted) return;
      answered = await showUpdateDialog(context, info);
      if (!answered) await WidgetsBinding.instance.endOfFrame;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
