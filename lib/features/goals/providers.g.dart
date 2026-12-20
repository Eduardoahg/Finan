// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(goalRepository)
final goalRepositoryProvider = GoalRepositoryProvider._();

final class GoalRepositoryProvider
    extends $FunctionalProvider<GoalRepository, GoalRepository, GoalRepository>
    with $Provider<GoalRepository> {
  GoalRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'goalRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$goalRepositoryHash();

  @$internal
  @override
  $ProviderElement<GoalRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  GoalRepository create(Ref ref) {
    return goalRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GoalRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GoalRepository>(value),
    );
  }
}

String _$goalRepositoryHash() => r'08489f2d5caa5be338b32a7a68558f4f776a8f00';

@ProviderFor(goals)
final goalsProvider = GoalsProvider._();

final class GoalsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Goal>>,
          List<Goal>,
          Stream<List<Goal>>
        >
    with $FutureModifier<List<Goal>>, $StreamProvider<List<Goal>> {
  GoalsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'goalsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$goalsHash();

  @$internal
  @override
  $StreamProviderElement<List<Goal>> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<List<Goal>> create(Ref ref) {
    return goals(ref);
  }
}

String _$goalsHash() => r'de29cd5e4e6f1c3b530ca3870ed4d38e546ca374';

@ProviderFor(goal)
final goalProvider = GoalFamily._();

final class GoalProvider
    extends $FunctionalProvider<AsyncValue<Goal?>, Goal?, Stream<Goal?>>
    with $FutureModifier<Goal?>, $StreamProvider<Goal?> {
  GoalProvider._({
    required GoalFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'goalProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$goalHash();

  @override
  String toString() {
    return r'goalProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<Goal?> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<Goal?> create(Ref ref) {
    final argument = this.argument as String;
    return goal(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is GoalProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$goalHash() => r'd8b9eab43cca210023ee6404700c436961d1a142';

final class GoalFamily extends $Family
    with $FunctionalFamilyOverride<Stream<Goal?>, String> {
  GoalFamily._()
    : super(
        retry: null,
        name: r'goalProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  GoalProvider call(String id) => GoalProvider._(argument: id, from: this);

  @override
  String toString() => r'goalProvider';
}

@ProviderFor(goalContributions)
final goalContributionsProvider = GoalContributionsFamily._();

final class GoalContributionsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<GoalContribution>>,
          List<GoalContribution>,
          Stream<List<GoalContribution>>
        >
    with
        $FutureModifier<List<GoalContribution>>,
        $StreamProvider<List<GoalContribution>> {
  GoalContributionsProvider._({
    required GoalContributionsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'goalContributionsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$goalContributionsHash();

  @override
  String toString() {
    return r'goalContributionsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<GoalContribution>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<GoalContribution>> create(Ref ref) {
    final argument = this.argument as String;
    return goalContributions(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is GoalContributionsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$goalContributionsHash() => r'298bc0f036d3e48b3efd67c9f855d4310852b4d7';

final class GoalContributionsFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<GoalContribution>>, String> {
  GoalContributionsFamily._()
    : super(
        retry: null,
        name: r'goalContributionsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  GoalContributionsProvider call(String goalId) =>
      GoalContributionsProvider._(argument: goalId, from: this);

  @override
  String toString() => r'goalContributionsProvider';
}

/// Unassigned money per account that holds a goal (may be negative).

@ProviderFor(unassignedByAccount)
final unassignedByAccountProvider = UnassignedByAccountProvider._();

/// Unassigned money per account that holds a goal (may be negative).

final class UnassignedByAccountProvider
    extends
        $FunctionalProvider<
          AsyncValue<Map<String, int>>,
          Map<String, int>,
          Stream<Map<String, int>>
        >
    with $FutureModifier<Map<String, int>>, $StreamProvider<Map<String, int>> {
  /// Unassigned money per account that holds a goal (may be negative).
  UnassignedByAccountProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'unassignedByAccountProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$unassignedByAccountHash();

  @$internal
  @override
  $StreamProviderElement<Map<String, int>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<Map<String, int>> create(Ref ref) {
    return unassignedByAccount(ref);
  }
}

String _$unassignedByAccountHash() =>
    r'994ae65d3e297df0813b3c0a4ff660f08cf68213';

/// Pace of an active goal, computed here (not in `build`): the interest
/// estimate simulates up to [GoalPace.maxMonths] months. Null while loading
/// or when the goal is not active.

@ProviderFor(goalPace)
final goalPaceProvider = GoalPaceFamily._();

/// Pace of an active goal, computed here (not in `build`): the interest
/// estimate simulates up to [GoalPace.maxMonths] months. Null while loading
/// or when the goal is not active.

final class GoalPaceProvider
    extends $FunctionalProvider<GoalPaceView?, GoalPaceView?, GoalPaceView?>
    with $Provider<GoalPaceView?> {
  /// Pace of an active goal, computed here (not in `build`): the interest
  /// estimate simulates up to [GoalPace.maxMonths] months. Null while loading
  /// or when the goal is not active.
  GoalPaceProvider._({
    required GoalPaceFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'goalPaceProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$goalPaceHash();

  @override
  String toString() {
    return r'goalPaceProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<GoalPaceView?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  GoalPaceView? create(Ref ref) {
    final argument = this.argument as String;
    return goalPace(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GoalPaceView? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GoalPaceView?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is GoalPaceProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$goalPaceHash() => r'fffe46be02921f3e75a2745c5b85b83eba8d6fb3';

/// Pace of an active goal, computed here (not in `build`): the interest
/// estimate simulates up to [GoalPace.maxMonths] months. Null while loading
/// or when the goal is not active.

final class GoalPaceFamily extends $Family
    with $FunctionalFamilyOverride<GoalPaceView?, String> {
  GoalPaceFamily._()
    : super(
        retry: null,
        name: r'goalPaceProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Pace of an active goal, computed here (not in `build`): the interest
  /// estimate simulates up to [GoalPace.maxMonths] months. Null while loading
  /// or when the goal is not active.

  GoalPaceProvider call(String goalId) =>
      GoalPaceProvider._(argument: goalId, from: this);

  @override
  String toString() => r'goalPaceProvider';
}
