// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(inboxRepository)
final inboxRepositoryProvider = InboxRepositoryProvider._();

final class InboxRepositoryProvider
    extends
        $FunctionalProvider<InboxRepository, InboxRepository, InboxRepository>
    with $Provider<InboxRepository> {
  InboxRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'inboxRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$inboxRepositoryHash();

  @$internal
  @override
  $ProviderElement<InboxRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  InboxRepository create(Ref ref) {
    return inboxRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(InboxRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<InboxRepository>(value),
    );
  }
}

String _$inboxRepositoryHash() => r'f474579f5b2734450c55c636240fa9f3be4adc22';

@ProviderFor(pendingItems)
final pendingItemsProvider = PendingItemsProvider._();

final class PendingItemsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<PendingItem>>,
          List<PendingItem>,
          Stream<List<PendingItem>>
        >
    with
        $FutureModifier<List<PendingItem>>,
        $StreamProvider<List<PendingItem>> {
  PendingItemsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pendingItemsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pendingItemsHash();

  @$internal
  @override
  $StreamProviderElement<List<PendingItem>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<PendingItem>> create(Ref ref) {
    return pendingItems(ref);
  }
}

String _$pendingItemsHash() => r'30147fbee2fcc8aac5f5aa62c79a8925cfcc17f6';

@ProviderFor(pendingCount)
final pendingCountProvider = PendingCountProvider._();

final class PendingCountProvider
    extends $FunctionalProvider<AsyncValue<int>, int, Stream<int>>
    with $FutureModifier<int>, $StreamProvider<int> {
  PendingCountProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pendingCountProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pendingCountHash();

  @$internal
  @override
  $StreamProviderElement<int> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<int> create(Ref ref) {
    return pendingCount(ref);
  }
}

String _$pendingCountHash() => r'8136754a3d9b25949743a4548548b39b520de40f';

@ProviderFor(notificationCapture)
final notificationCaptureProvider = NotificationCaptureProvider._();

final class NotificationCaptureProvider
    extends
        $FunctionalProvider<
          NotificationCapture,
          NotificationCapture,
          NotificationCapture
        >
    with $Provider<NotificationCapture> {
  NotificationCaptureProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationCaptureProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationCaptureHash();

  @$internal
  @override
  $ProviderElement<NotificationCapture> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  NotificationCapture create(Ref ref) {
    return notificationCapture(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NotificationCapture value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NotificationCapture>(value),
    );
  }
}

String _$notificationCaptureHash() =>
    r'5a5274061ce0883243a15cb0ed54f0eac0dde45b';

@ProviderFor(imageTextReader)
final imageTextReaderProvider = ImageTextReaderProvider._();

final class ImageTextReaderProvider
    extends
        $FunctionalProvider<ImageTextReader, ImageTextReader, ImageTextReader>
    with $Provider<ImageTextReader> {
  ImageTextReaderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'imageTextReaderProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$imageTextReaderHash();

  @$internal
  @override
  $ProviderElement<ImageTextReader> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ImageTextReader create(Ref ref) {
    return imageTextReader(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ImageTextReader value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ImageTextReader>(value),
    );
  }
}

String _$imageTextReaderHash() => r'a983c0f8bb9b91902414c12924793761811165ee';

@ProviderFor(shareInbox)
final shareInboxProvider = ShareInboxProvider._();

final class ShareInboxProvider
    extends $FunctionalProvider<ShareInbox, ShareInbox, ShareInbox>
    with $Provider<ShareInbox> {
  ShareInboxProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'shareInboxProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$shareInboxHash();

  @$internal
  @override
  $ProviderElement<ShareInbox> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ShareInbox create(Ref ref) {
    return shareInbox(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ShareInbox value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ShareInbox>(value),
    );
  }
}

String _$shareInboxHash() => r'5e4561f8864affcd6e28868e1a5ab318a24be79e';

@ProviderFor(notificationIngestor)
final notificationIngestorProvider = NotificationIngestorProvider._();

final class NotificationIngestorProvider
    extends
        $FunctionalProvider<
          NotificationIngestor,
          NotificationIngestor,
          NotificationIngestor
        >
    with $Provider<NotificationIngestor> {
  NotificationIngestorProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationIngestorProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationIngestorHash();

  @$internal
  @override
  $ProviderElement<NotificationIngestor> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  NotificationIngestor create(Ref ref) {
    return notificationIngestor(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NotificationIngestor value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NotificationIngestor>(value),
    );
  }
}

String _$notificationIngestorHash() =>
    r'57239658d0864ae7a6078104909b45a0dfa2e7fe';

/// True while the local database can be opened: always with cloud off, and
/// with cloud on once a session exists and its account database is prepared.
/// Does not wait for the first cloud pull: draining only writes locally.

@ProviderFor(notificationDrainReady)
final notificationDrainReadyProvider = NotificationDrainReadyProvider._();

/// True while the local database can be opened: always with cloud off, and
/// with cloud on once a session exists and its account database is prepared.
/// Does not wait for the first cloud pull: draining only writes locally.

final class NotificationDrainReadyProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// True while the local database can be opened: always with cloud off, and
  /// with cloud on once a session exists and its account database is prepared.
  /// Does not wait for the first cloud pull: draining only writes locally.
  NotificationDrainReadyProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationDrainReadyProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationDrainReadyHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return notificationDrainReady(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$notificationDrainReadyHash() =>
    r'9db03ee2c8340492480f967ad573147661af0234';

/// Turns capture off and empties the native queue as soon as a session ends
/// (sign-out, deleted account, refused session) or changes owner, and at start
/// when nobody is signed in. The switch, the chosen apps and the queue are
/// device-wide: left alone they would keep collecting bank text nobody can see
/// and hand it to the next account. Does nothing when cloud is off or capture
/// is unsupported.

@ProviderFor(notificationSessionEnd)
final notificationSessionEndProvider = NotificationSessionEndProvider._();

/// Turns capture off and empties the native queue as soon as a session ends
/// (sign-out, deleted account, refused session) or changes owner, and at start
/// when nobody is signed in. The switch, the chosen apps and the queue are
/// device-wide: left alone they would keep collecting bank text nobody can see
/// and hand it to the next account. Does nothing when cloud is off or capture
/// is unsupported.

final class NotificationSessionEndProvider
    extends $FunctionalProvider<void, void, void>
    with $Provider<void> {
  /// Turns capture off and empties the native queue as soon as a session ends
  /// (sign-out, deleted account, refused session) or changes owner, and at start
  /// when nobody is signed in. The switch, the chosen apps and the queue are
  /// device-wide: left alone they would keep collecting bank text nobody can see
  /// and hand it to the next account. Does nothing when cloud is off or capture
  /// is unsupported.
  NotificationSessionEndProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationSessionEndProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationSessionEndHash();

  @$internal
  @override
  $ProviderElement<void> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  void create(Ref ref) {
    return notificationSessionEnd(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$notificationSessionEndHash() =>
    r'dc528e4ec87b2bc27fe867d1c4747a896fadff20';

/// Forgets what was shared to Finan and not yet opened when a session ends or
/// changes owner, so another account never sees it. The first known state never
/// clears: a share made while signed out opens after sign-in.
/// Does nothing when cloud is off or sharing is unsupported.

@ProviderFor(shareSessionEnd)
final shareSessionEndProvider = ShareSessionEndProvider._();

/// Forgets what was shared to Finan and not yet opened when a session ends or
/// changes owner, so another account never sees it. The first known state never
/// clears: a share made while signed out opens after sign-in.
/// Does nothing when cloud is off or sharing is unsupported.

final class ShareSessionEndProvider
    extends $FunctionalProvider<void, void, void>
    with $Provider<void> {
  /// Forgets what was shared to Finan and not yet opened when a session ends or
  /// changes owner, so another account never sees it. The first known state never
  /// clears: a share made while signed out opens after sign-in.
  /// Does nothing when cloud is off or sharing is unsupported.
  ShareSessionEndProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'shareSessionEndProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$shareSessionEndHash();

  @$internal
  @override
  $ProviderElement<void> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  void create(Ref ref) {
    return shareSessionEnd(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$shareSessionEndHash() => r'd9f8e3050841609fd0685a4f4be75e9ba9f07a25';
