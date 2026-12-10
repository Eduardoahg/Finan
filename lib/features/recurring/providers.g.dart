// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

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
    r'2a9498866fd947ecb395b1db30a578a6a5556954';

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
    r'5be678166d9eea575167250ecc882771b2963ec5';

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
