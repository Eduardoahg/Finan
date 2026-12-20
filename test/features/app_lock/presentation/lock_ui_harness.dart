import 'package:finan_app/app/app.dart';
import 'package:finan_app/app/router.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/features/app_lock/domain/lock_store.dart';
import 'package:finan_app/features/app_lock/providers.dart';
import 'package:finan_app/features/auth/domain/auth_state.dart';
import 'package:finan_app/features/auth/providers.dart';
import 'package:finan_app/features/sync/domain/setup_outcome.dart';
import 'package:finan_app/features/sync/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/sync/fake_sync_remote.dart';
import '../../auth/fake_auth_repository.dart';
import '../../loans/presentation/loan_ui_harness.dart';
import '../../sync/data/account_database_bootstrap_test.dart' show MemRegistry;
import '../../sync/fake_local_database_store.dart';
import '../fakes.dart';

class MovableClock extends Clock {
  MovableClock(this.time);
  DateTime time;
  @override
  DateTime now() => time;
}

/// A widget test that closes the database at the end, as Drift needs.
void lockTest(
  String name,
  Future<void> Function(WidgetTester tester, LockUiHarness h) body, {
  TestVariant<Object?> variant = const DefaultTestVariant(),
}) {
  testWidgets(name, variant: variant, (tester) async {
    final h = LockUiHarness(tester);
    await body(tester, h);
    await h.base.dispose();
  });
}

/// The whole app signed in as Ana, with a lock and fakes for the device.
class LockUiHarness {
  LockUiHarness(this.tester) : base = LoanUiHarness(tester);

  final WidgetTester tester;
  final LoanUiHarness base;
  final clock = MovableClock(DateTime(2026, 12, 10, 8));
  final auth = FakeAuthRepository(
    initial: const AuthState.signedIn(email: 'ana@example.com', userId: 'u1'),
  );
  final hasher = FakeHasher();
  final biometrics = FakeBiometrics();
  late final FakeLockStore store;

  Future<void> mount(StoredLock stored, {bool cloud = true, bool settle = true}) async {
    await base.start();
    store = FakeLockStore(stored);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(base.f.db),
          clockProvider.overrideWithValue(clock),
          cloudEnabledProvider.overrideWithValue(cloud),
          if (cloud) ...[
            connectivityMonitorProvider.overrideWithValue(null),
            authRepositoryProvider.overrideWithValue(auth),
            authStateProvider.overrideWith((ref) => auth.watchState()),
            accountSetupProvider.overrideWith((ref, userId) async => const SetupReady()),
            syncRemoteProvider.overrideWithValue(FakeSyncRemote(userId: 'u1')),
          ],
          localDatabaseStoreProvider.overrideWithValue(FakeLocalDatabaseStore()),
          deviceRegistryProvider.overrideWithValue(MemRegistry()),
          initialLockProvider.overrideWithValue(stored),
          lockStoreProvider.overrideWithValue(store),
          pinHasherProvider.overrideWithValue(hasher),
          biometricAuthProvider.overrideWithValue(biometrics),
        ],
        child: const FinanApp(),
      ),
    );
    if (settle) await tester.pumpAndSettle();
  }

  ProviderContainer get container =>
      ProviderScope.containerOf(tester.element(find.byType(FinanApp)));

  Future<void> go(String location) async {
    container.read(routerProvider).go(location);
    await tester.pumpAndSettle();
  }

  String get location =>
      container.read(routerProvider).routerDelegate.currentConfiguration.uri.toString();

  Future<void> type(String pin) async {
    for (final d in pin.split('')) {
      await tester.tap(find.byKey(ValueKey('pin-$d')));
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  /// Leaves the app for [away] and comes back.
  Future<void> leave(Duration away, {AppLifecycleState to = AppLifecycleState.paused}) async {
    final steps = [
      AppLifecycleState.inactive,
      if (to != AppLifecycleState.inactive) AppLifecycleState.hidden,
      if (to == AppLifecycleState.paused) AppLifecycleState.paused,
    ];
    for (final s in steps) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    clock.time = clock.time.add(away);
    for (final s in [...steps.reversed.skip(1), AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pumpAndSettle();
  }
}

final lockScreen = find.byKey(const ValueKey('lock-page'));
