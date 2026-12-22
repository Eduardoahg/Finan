import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router.dart';
import '../../../core/db/database_provider.dart';
import '../../../core/logging/app_logger.dart';
import '../../app_lock/providers.dart';
import '../domain/share_inbox.dart';
import '../providers.dart';
import 'paste_alert_args.dart';
import 'paste_alert_incoming.dart';

/// Takes what another app shared to Finan and opens «Pegar alerta» with it, on
/// the first frame, when the app returns to the foreground and when native
/// reports a new share. Waits while the app is locked or the account database
/// is not ready: the shared item stays on the native side until then.
/// Renders [child] untouched and shows no UI. Inert where nothing can be shared.
class ShareRunner extends ConsumerStatefulWidget {
  const ShareRunner({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<ShareRunner> createState() => _ShareRunnerState();
}

class _ShareRunnerState extends ConsumerState<ShareRunner> with WidgetsBindingObserver {
  bool _running = false;
  bool _again = false;
  StreamSubscription<void>? _sub;
  SharedPayload? _held;
  int _epoch = 0;

  bool get _canOpen =>
      mounted && ref.read(notificationDrainReadyProvider) && !ref.read(isAppLockedProvider);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final inbox = ref.read(shareInboxProvider);
    if (inbox.supported) {
      _sub = inbox.onShared.listen((_) => unawaited(_run()));
      WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_run()));
    }
  }

  @override
  void dispose() {
    unawaited(_sub?.cancel());
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_run());
  }

  Future<void> _run() async {
    if (!ref.read(shareInboxProvider).supported) return;
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    try {
      do {
        _again = false;
        // Not takePending() yet: it forgets the item, so only ask when it can open.
        if (!_canOpen) return;
        final epoch = _epoch;
        final payload = _held ?? await ref.read(shareInboxProvider).takePending();
        _held = null;
        // The account changed while asking: that item belongs to the old one.
        if (payload == null || epoch != _epoch) continue;
        if (!_canOpen) {
          // Locked while asking: it is already taken, so open it once allowed.
          _held = payload;
          return;
        }
        _open(payload);
        // Something else may have been shared meanwhile.
        _again = true;
      } while (_again);
    } on Object catch (e, st) {
      AppLogger.error('opening shared item failed', e, st);
    } finally {
      _running = false;
    }
  }

  void _open(SharedPayload payload) {
    final args = switch (payload) {
      SharedText(:final text) => PasteAlertArgs.text(text),
      SharedImage() => PasteAlertArgs.sharedImage(),
    };
    final router = ref.read(routerProvider);
    final matches = router.routerDelegate.currentConfiguration.matches;
    final here = matches.isEmpty ? null : matches.last.matchedLocation;
    if (here == Routes.pasteAlert) {
      // `go` would rebuild the page and lose typed text: the open page takes them.
      ref.read(pasteAlertIncomingProvider.notifier).deliver(args);
    } else {
      unawaited(router.push<void>(Routes.pasteAlert, extra: args));
    }
  }

  @override
  Widget build(BuildContext context) {
    ref
      ..listen(shareSessionEndProvider, (_, _) {})
      ..listen(sessionUserIdProvider, (previous, next) {
        if (previous == next) return;
        // Whatever was held or handed over belongs to the previous account.
        _epoch++;
        _held = null;
        ref.read(pasteAlertIncomingProvider.notifier).clear();
      })
      ..listen(isAppLockedProvider, (previous, locked) {
        if (!locked) unawaited(_run());
      })
      ..listen(notificationDrainReadyProvider, (previous, ready) {
        if (ready && previous != true) unawaited(_run());
      });
    return widget.child;
  }
}
