import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'paste_alert_args.dart';

part 'paste_alert_incoming.g.dart';

/// Hands a share to «Pegar alerta» while it is already open. go_router builds
/// a fresh page for `go` to the same location, which would lose what the
/// person typed; the open page listens here instead and decides what to do.
/// UI-only state: it holds the latest delivered args, never persisted.
@Riverpod(keepAlive: true)
class PasteAlertIncoming extends _$PasteAlertIncoming {
  @override
  PasteAlertArgs? build() => null;

  /// Every share is its own args instance, so each one notifies.
  void deliver(PasteAlertArgs args) => state = args;

  /// Drops an undelivered share, e.g. when the account changes.
  void clear() => state = null;
}
