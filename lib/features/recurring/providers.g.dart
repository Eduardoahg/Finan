// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Notices show on the lock screen of the device: no amounts there while they
/// are hidden or Finan asks for a PIN.

@ProviderFor(hideNoticeAmounts)
final hideNoticeAmountsProvider = HideNoticeAmountsProvider._();

/// Notices show on the lock screen of the device: no amounts there while they
/// are hidden or Finan asks for a PIN.

final class HideNoticeAmountsProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Notices show on the lock screen of the device: no amounts there while they
  /// are hidden or Finan asks for a PIN.
  HideNoticeAmountsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hideNoticeAmountsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hideNoticeAmountsHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return hideNoticeAmounts(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$hideNoticeAmountsHash() => r'e98288fca2ebf400077f1e521025ea437c225328';

@ProviderFor(recurringRepository)
final recurringRepositoryProvider = RecurringRepositoryProvider._();

final class RecurringRepositoryProvider
    extends
        $FunctionalProvider<
          RecurringRepository,
          RecurringRepository,
          RecurringRepository
        >
    with $Provider<RecurringRepository> {
  RecurringRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recurringRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recurringRepositoryHash();

  @$internal
  @override
  $ProviderElement<RecurringRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  RecurringRepository create(Ref ref) {
    return recurringRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RecurringRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RecurringRepository>(value),
    );
  }
}

String _$recurringRepositoryHash() =>
    r'57edab5399b3b047411571b6c479c5ba29798e19';

/// OS notification plugin. Null by default (tests, Web, Linux, macOS);
/// `bootstrap` overrides it with [createSystemNotificationPlugin] on Android
/// and Windows.

@ProviderFor(systemNotificationPlugin)
final systemNotificationPluginProvider = SystemNotificationPluginProvider._();

/// OS notification plugin. Null by default (tests, Web, Linux, macOS);
/// `bootstrap` overrides it with [createSystemNotificationPlugin] on Android
/// and Windows.

final class SystemNotificationPluginProvider
    extends
        $FunctionalProvider<
          FlutterNotificationPlugin?,
          FlutterNotificationPlugin?,
          FlutterNotificationPlugin?
        >
    with $Provider<FlutterNotificationPlugin?> {
  /// OS notification plugin. Null by default (tests, Web, Linux, macOS);
  /// `bootstrap` overrides it with [createSystemNotificationPlugin] on Android
  /// and Windows.
  SystemNotificationPluginProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'systemNotificationPluginProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$systemNotificationPluginHash();

  @$internal
  @override
  $ProviderElement<FlutterNotificationPlugin?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  FlutterNotificationPlugin? create(Ref ref) {
    return systemNotificationPlugin(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FlutterNotificationPlugin? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FlutterNotificationPlugin?>(value),
    );
  }
}

String _$systemNotificationPluginHash() =>
    r'83cfd5be3727ae9e667acac30e7bdf3cdd3bdeb9';

/// What the system lets Finan's notices do on this device. Punctual where
/// there are no system notices (Web): there is nothing to fix.

@ProviderFor(noticeAccess)
final noticeAccessProvider = NoticeAccessProvider._();

/// What the system lets Finan's notices do on this device. Punctual where
/// there are no system notices (Web): there is nothing to fix.

final class NoticeAccessProvider
    extends
        $FunctionalProvider<
          AsyncValue<NoticeAccess>,
          NoticeAccess,
          FutureOr<NoticeAccess>
        >
    with $FutureModifier<NoticeAccess>, $FutureProvider<NoticeAccess> {
  /// What the system lets Finan's notices do on this device. Punctual where
  /// there are no system notices (Web): there is nothing to fix.
  NoticeAccessProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'noticeAccessProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$noticeAccessHash();

  @$internal
  @override
  $FutureProviderElement<NoticeAccess> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<NoticeAccess> create(Ref ref) {
    return noticeAccess(ref);
  }
}

String _$noticeAccessHash() => r'cf8d0d70aa5bb7d47164b00f346d2d662762a0d8';

/// True once the user chose to live with late notices on this device.

@ProviderFor(lateNoticesAccepted)
final lateNoticesAcceptedProvider = LateNoticesAcceptedProvider._();

/// True once the user chose to live with late notices on this device.

final class LateNoticesAcceptedProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, FutureOr<bool>>
    with $FutureModifier<bool>, $FutureProvider<bool> {
  /// True once the user chose to live with late notices on this device.
  LateNoticesAcceptedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'lateNoticesAcceptedProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$lateNoticesAcceptedHash();

  @$internal
  @override
  $FutureProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<bool> create(Ref ref) {
    return lateNoticesAccepted(ref);
  }
}

String _$lateNoticesAcceptedHash() =>
    r'57116dadbd7fc37e8ae5808c8f85926aad9a6876';

@ProviderFor(notificationPermissionStore)
final notificationPermissionStoreProvider =
    NotificationPermissionStoreProvider._();

final class NotificationPermissionStoreProvider
    extends
        $FunctionalProvider<
          NotificationPermissionStore,
          NotificationPermissionStore,
          NotificationPermissionStore
        >
    with $Provider<NotificationPermissionStore> {
  NotificationPermissionStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationPermissionStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationPermissionStoreHash();

  @$internal
  @override
  $ProviderElement<NotificationPermissionStore> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  NotificationPermissionStore create(Ref ref) {
    return notificationPermissionStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NotificationPermissionStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NotificationPermissionStore>(value),
    );
  }
}

String _$notificationPermissionStoreHash() =>
    r'782b68724f7a76bcad1e23a71e4fc44dacd0a678';

/// The only path to the OS scheduler: merges recurring, loan, card and
/// savings notices. One per session (see [noticeSessionEnd]).

@ProviderFor(noticeHub)
final noticeHubProvider = NoticeHubProvider._();

/// The only path to the OS scheduler: merges recurring, loan, card and
/// savings notices. One per session (see [noticeSessionEnd]).

final class NoticeHubProvider
    extends $FunctionalProvider<NoticeHub, NoticeHub, NoticeHub>
    with $Provider<NoticeHub> {
  /// The only path to the OS scheduler: merges recurring, loan, card and
  /// savings notices. One per session (see [noticeSessionEnd]).
  NoticeHubProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'noticeHubProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$noticeHubHash();

  @$internal
  @override
  $ProviderElement<NoticeHub> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  NoticeHub create(Ref ref) {
    return noticeHub(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NoticeHub value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NoticeHub>(value),
    );
  }
}

String _$noticeHubHash() => r'673e5cea1ddfa5ad0ab74aa7ae299fb50e438a66';

/// Cancels the OS notices of an account as soon as its session ends
/// (sign-out, deleted account, refused session), and at start when nobody is
/// signed in: they name its loans, cards and rules, and would keep firing for
/// whoever uses the device next. The next account schedules its own when
/// `RecurringRunner` runs. Does nothing when cloud is off.

@ProviderFor(noticeSessionEnd)
final noticeSessionEndProvider = NoticeSessionEndProvider._();

/// Cancels the OS notices of an account as soon as its session ends
/// (sign-out, deleted account, refused session), and at start when nobody is
/// signed in: they name its loans, cards and rules, and would keep firing for
/// whoever uses the device next. The next account schedules its own when
/// `RecurringRunner` runs. Does nothing when cloud is off.

final class NoticeSessionEndProvider
    extends $FunctionalProvider<void, void, void>
    with $Provider<void> {
  /// Cancels the OS notices of an account as soon as its session ends
  /// (sign-out, deleted account, refused session), and at start when nobody is
  /// signed in: they name its loans, cards and rules, and would keep firing for
  /// whoever uses the device next. The next account schedules its own when
  /// `RecurringRunner` runs. Does nothing when cloud is off.
  NoticeSessionEndProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'noticeSessionEndProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$noticeSessionEndHash();

  @$internal
  @override
  $ProviderElement<void> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  void create(Ref ref) {
    return noticeSessionEnd(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$noticeSessionEndHash() => r'9c5424bafa38484b8f7747dee8b4332ca3b5c5df';

@ProviderFor(notificationScheduler)
final notificationSchedulerProvider = NotificationSchedulerProvider._();

final class NotificationSchedulerProvider
    extends
        $FunctionalProvider<
          NotificationScheduler,
          NotificationScheduler,
          NotificationScheduler
        >
    with $Provider<NotificationScheduler> {
  NotificationSchedulerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationSchedulerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationSchedulerHash();

  @$internal
  @override
  $ProviderElement<NotificationScheduler> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  NotificationScheduler create(Ref ref) {
    return notificationScheduler(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NotificationScheduler value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NotificationScheduler>(value),
    );
  }
}

String _$notificationSchedulerHash() =>
    r'47ed61b9f652722eccabef043ca348e1ff959f7b';

@ProviderFor(recurringRules)
final recurringRulesProvider = RecurringRulesProvider._();

final class RecurringRulesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<RecurringRule>>,
          List<RecurringRule>,
          Stream<List<RecurringRule>>
        >
    with
        $FutureModifier<List<RecurringRule>>,
        $StreamProvider<List<RecurringRule>> {
  RecurringRulesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recurringRulesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recurringRulesHash();

  @$internal
  @override
  $StreamProviderElement<List<RecurringRule>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<RecurringRule>> create(Ref ref) {
    return recurringRules(ref);
  }
}

String _$recurringRulesHash() => r'6fa206f23e2859f9934d70712ef327211c62dd0b';

@ProviderFor(pendingOccurrences)
final pendingOccurrencesProvider = PendingOccurrencesProvider._();

final class PendingOccurrencesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<PendingOccurrence>>,
          List<PendingOccurrence>,
          Stream<List<PendingOccurrence>>
        >
    with
        $FutureModifier<List<PendingOccurrence>>,
        $StreamProvider<List<PendingOccurrence>> {
  PendingOccurrencesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pendingOccurrencesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pendingOccurrencesHash();

  @$internal
  @override
  $StreamProviderElement<List<PendingOccurrence>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<PendingOccurrence>> create(Ref ref) {
    return pendingOccurrences(ref);
  }
}

String _$pendingOccurrencesHash() =>
    r'0d1f891b7af0b59de3639a6ca0a22581c9791ffb';

@ProviderFor(autoSkipped)
final autoSkippedProvider = AutoSkippedProvider._();

final class AutoSkippedProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<PendingOccurrence>>,
          List<PendingOccurrence>,
          Stream<List<PendingOccurrence>>
        >
    with
        $FutureModifier<List<PendingOccurrence>>,
        $StreamProvider<List<PendingOccurrence>> {
  AutoSkippedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'autoSkippedProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$autoSkippedHash();

  @$internal
  @override
  $StreamProviderElement<List<PendingOccurrence>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<PendingOccurrence>> create(Ref ref) {
    return autoSkipped(ref);
  }
}

String _$autoSkippedHash() => r'39c77b127cafe513341f5fb160d8cee65c206805';
