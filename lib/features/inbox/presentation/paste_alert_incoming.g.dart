// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'paste_alert_incoming.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Hands a share to «Pegar alerta» while it is already open. go_router builds
/// a fresh page for `go` to the same location, which would lose what the
/// person typed; the open page listens here instead and decides what to do.
/// UI-only state: it holds the latest delivered args, never persisted.

@ProviderFor(PasteAlertIncoming)
final pasteAlertIncomingProvider = PasteAlertIncomingProvider._();

/// Hands a share to «Pegar alerta» while it is already open. go_router builds
/// a fresh page for `go` to the same location, which would lose what the
/// person typed; the open page listens here instead and decides what to do.
/// UI-only state: it holds the latest delivered args, never persisted.
final class PasteAlertIncomingProvider
    extends $NotifierProvider<PasteAlertIncoming, PasteAlertArgs?> {
  /// Hands a share to «Pegar alerta» while it is already open. go_router builds
  /// a fresh page for `go` to the same location, which would lose what the
  /// person typed; the open page listens here instead and decides what to do.
  /// UI-only state: it holds the latest delivered args, never persisted.
  PasteAlertIncomingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pasteAlertIncomingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pasteAlertIncomingHash();

  @$internal
  @override
  PasteAlertIncoming create() => PasteAlertIncoming();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PasteAlertArgs? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PasteAlertArgs?>(value),
    );
  }
}

String _$pasteAlertIncomingHash() =>
    r'a590cf3f6c23e452f8b75fafd365cda4316de220';

/// Hands a share to «Pegar alerta» while it is already open. go_router builds
/// a fresh page for `go` to the same location, which would lose what the
/// person typed; the open page listens here instead and decides what to do.
/// UI-only state: it holds the latest delivered args, never persisted.

abstract class _$PasteAlertIncoming extends $Notifier<PasteAlertArgs?> {
  PasteAlertArgs? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<PasteAlertArgs?, PasteAlertArgs?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<PasteAlertArgs?, PasteAlertArgs?>,
              PasteAlertArgs?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
