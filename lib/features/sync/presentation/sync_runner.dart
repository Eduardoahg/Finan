import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/providers.dart';
import '../domain/setup_outcome.dart';
import '../providers.dart';

/// Keeps the session's [syncSchedulerProvider] alive and tells it when the
/// app is in the foreground; also keeps the deleted-account cleanup
/// listening and says once when a download left older local data aside.
/// Renders [child] untouched and shows no UI.
class SyncRunner extends ConsumerStatefulWidget {
  const SyncRunner({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<SyncRunner> createState() => _SyncRunnerState();
}

class _SyncRunnerState extends ConsumerState<SyncRunner> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Same states as the connectivity monitor: hidden or paused is the
    // background, where nothing syncs.
    _lifecycle = AppLifecycleListener(
      onResume: _resumed,
      onHide: () => _foreground(false),
      onPause: () => _foreground(false),
    );
  }

  /// Coming back from the background syncs by itself. A window that only lost
  /// the focus never left the foreground, so it has to ask.
  void _resumed() {
    final onlyLostFocus = ref.read(appForegroundProvider);
    _foreground(true);
    if (onlyLostFocus && ref.read(cloudEnabledProvider)) {
      unawaited(ref.read(syncSchedulerProvider)?.syncNow());
    }
  }

  void _foreground(bool value) => ref.read(appForegroundProvider.notifier).set(value);

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(cloudEnabledProvider)) {
      ref
        ..listen(syncSchedulerProvider, (_, _) {})
        ..listen(currentAccountSetupProvider, (previous, setup) {
          if (setup?.value case SetupReady(hiddenLocalData: true)
              when previous?.value is! SetupReady) {
            showRootMessage(lookupAppLocalizations(const Locale('es')).setupHiddenLocalData);
          }
        })
        ..listen(accountGoneCleanupProvider, (_, _) {});
    }
    return widget.child;
  }
}
