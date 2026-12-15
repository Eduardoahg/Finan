import 'package:finan_app/app/app.dart';
import 'package:finan_app/app/router.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/features/auth/domain/auth_mode.dart';
import 'package:finan_app/features/auth/domain/auth_state.dart';
import 'package:finan_app/features/auth/presentation/auth_code_args.dart';
import 'package:finan_app/features/auth/presentation/welcome_page.dart';
import 'package:finan_app/features/auth/providers.dart';
import 'package:finan_app/features/dashboard/presentation/dashboard_page.dart';
import 'package:finan_app/features/sync/domain/setup_outcome.dart';
import 'package:finan_app/features/sync/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../core/sync/fake_sync_remote.dart';
import '../features/auth/fake_auth_repository.dart';
import '../features/loans/presentation/loan_ui_harness.dart';

const _signedInAna = AuthState.signedIn(email: 'ana@example.com', userId: 'u1');

Future<void> _mount(
  WidgetTester tester,
  LoanUiHarness h,
  FakeAuthRepository repo, {
  bool online = true,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(h.f.db),
        clockProvider.overrideWithValue(h.f.clock),
        cloudEnabledProvider.overrideWithValue(true),
        connectivityMonitorProvider.overrideWithValue(null),
        onlineProvider.overrideWith((ref) => Stream<bool>.value(online)),
        authRepositoryProvider.overrideWithValue(repo),
        authStateProvider.overrideWith((ref) => repo.watchState()),
        // The account database is the overridden one: no first-sign-in setup.
        accountSetupProvider.overrideWith((ref, userId) async => const SetupReady()),
        syncRemoteProvider.overrideWithValue(FakeSyncRemote(userId: 'u1')),
      ],
      child: const FinanApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void _go(WidgetTester tester, String location) {
  ProviderScope.containerOf(tester.element(find.byType(FinanApp)))
      .read(routerProvider)
      .go(location);
}

void main() {
  testWidgets('signed out: first frame is the welcome page', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    await _mount(tester, h, FakeAuthRepository());
    expect(find.byType(WelcomePage), findsOneWidget);
    expect(find.byType(DashboardPage), findsNothing);
    await h.dispose();
  });

  testWidgets('signed in: first frame is home even when offline', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    await _mount(tester, h, FakeAuthRepository(initial: _signedInAna), online: false);
    expect(find.byType(DashboardPage), findsOneWidget);
    expect(find.byType(WelcomePage), findsNothing);
    await h.dispose();
  });

  testWidgets('losing the session on /more/account shows the welcome page', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final repo = FakeAuthRepository(initial: _signedInAna);
    await _mount(tester, h, repo);
    _go(tester, Routes.userAccount);
    await tester.pumpAndSettle();
    expect(find.byType(WelcomePage), findsNothing);

    repo.emit(const AuthState.local());
    await tester.pumpAndSettle();
    expect(find.byType(WelcomePage), findsOneWidget);
    await h.dispose();
  });

  testWidgets('code route without extra lands on the welcome page', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    await _mount(tester, h, FakeAuthRepository());
    _go(tester, Routes.authCode);
    await tester.pumpAndSettle();
    expect(find.byType(WelcomePage), findsOneWidget);
    await h.dispose();
  });

  testWidgets('signing in while on the code route lands on home', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    final repo = FakeAuthRepository();
    await _mount(tester, h, repo);
    ProviderScope.containerOf(tester.element(find.byType(FinanApp)))
        .read(routerProvider)
        .go(
          Routes.authCode,
          extra: const AuthCodeArgs(email: 'ana@example.com', mode: AuthMode.signIn),
        );
    await tester.pumpAndSettle();
    expect(find.byType(WelcomePage), findsNothing);
    repo.emit(_signedInAna);
    await tester.pumpAndSettle();
    expect(find.byType(DashboardPage), findsOneWidget);
    expect(find.byType(WelcomePage), findsNothing);
    await h.dispose();
  });
}
