import 'dart:async';

import 'package:finan_app/app/app.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/features/auth/domain/auth_state.dart';
import 'package:finan_app/features/auth/presentation/welcome_page.dart';
import 'package:finan_app/features/auth/providers.dart';
import 'package:finan_app/features/dashboard/presentation/dashboard_page.dart';
import 'package:finan_app/features/sync/domain/setup_outcome.dart';
import 'package:finan_app/features/sync/presentation/account_setup_page.dart';
import 'package:finan_app/features/sync/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../core/sync/fake_sync_remote.dart';
import '../../auth/fake_auth_repository.dart';
import '../../loans/presentation/loan_ui_harness.dart';
import '../data/account_database_bootstrap_test.dart' show MemRegistry;
import '../fake_local_database_store.dart';

const _ana = AuthState.signedIn(email: 'ana@example.com', userId: 'u1');

Future<void> _mount(
  WidgetTester tester,
  LoanUiHarness h,
  Future<SetupOutcome> Function() setup, {
  FakeAuthRepository? auth,
  FakeLocalDatabaseStore? store,
}) async {
  final repo = auth ?? FakeAuthRepository(initial: _ana);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(h.f.db),
        clockProvider.overrideWithValue(h.f.clock),
        cloudEnabledProvider.overrideWithValue(true),
        connectivityMonitorProvider.overrideWithValue(null),
        onlineProvider.overrideWith((ref) => Stream<bool>.value(true)),
        authRepositoryProvider.overrideWithValue(repo),
        authStateProvider.overrideWith((ref) => repo.watchState()),
        syncRemoteProvider.overrideWithValue(FakeSyncRemote(userId: 'u1')),
        localDatabaseStoreProvider.overrideWithValue(store ?? FakeLocalDatabaseStore()),
        deviceRegistryProvider.overrideWithValue(MemRegistry()),
        accountSetupProvider.overrideWith((ref, userId) => setup()),
      ],
      child: const FinanApp(),
    ),
  );
  // The spinner never settles: pump frames instead.
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets('loading shows the download message, then ready lands on home', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final done = Completer<SetupOutcome>();
    await _mount(tester, h, () => done.future);

    expect(find.byType(AccountSetupPage), findsOneWidget);
    expect(find.text('Bajando tus datos…'), findsOneWidget);
    expect(find.byType(DashboardPage), findsNothing);

    done.complete(const SetupReady());
    await tester.pumpAndSettle();
    expect(find.byType(AccountSetupPage), findsNothing);
    expect(find.byType(DashboardPage), findsOneWidget);
    await h.dispose();
  });

  testWidgets('a download that left older local data aside says so on home', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final done = Completer<SetupOutcome>();
    await _mount(tester, h, () => done.future);
    done.complete(const SetupReady(hiddenLocalData: true));
    await tester.pumpAndSettle();
    expect(find.byType(DashboardPage), findsOneWidget);
    expect(find.textContaining('datos de antes de tener cuenta'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('no connection shows the message and retry tries again', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    var calls = 0;
    await _mount(tester, h, () async {
      calls++;
      return calls == 1 ? const SetupNeedsConnection() : const SetupReady();
    });

    expect(find.text('Necesitas conexión para la primera vez con esta cuenta'), findsOneWidget);
    expect(find.byType(DashboardPage), findsNothing);

    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.byType(DashboardPage), findsOneWidget);
    await h.dispose();
  });

  for (final outcome in const [SetupFailed(), SetupNeedsConnection()]) {
    testWidgets('signing out of a stopped setup keeps the local data (${outcome.runtimeType})', (
      tester,
    ) async {
      final h = LoanUiHarness(tester);
      await h.start();
      final auth = FakeAuthRepository(initial: _ana);
      final store = FakeLocalDatabaseStore();
      await _mount(tester, h, () async => outcome, auth: auth, store: store);
      expect(find.byType(AccountSetupPage), findsOneWidget);
      await tester.tap(find.text('Cerrar sesión'));
      await tester.pumpAndSettle();
      expect(auth.signOutCalls, 1);
      expect(find.byType(WelcomePage), findsOneWidget);
      expect(store.deleted, isEmpty);
      await h.dispose();
    });
  }

  testWidgets('a failed setup offers retry too', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    await _mount(tester, h, () async => const SetupFailed());
    expect(
      find.text('No pudimos preparar tus datos en este dispositivo. Intenta de nuevo.'),
      findsOneWidget,
    );
    expect(find.text('Reintentar'), findsOneWidget);
    expect(find.byType(DashboardPage), findsNothing);
    await h.dispose();
  });
}
