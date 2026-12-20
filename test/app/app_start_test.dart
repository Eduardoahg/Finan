import 'package:finan_app/app/app.dart';
import 'package:finan_app/app/app_start.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/supabase/cloud_start.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/features/auth/presentation/welcome_page.dart';
import 'package:finan_app/features/auth/providers.dart';
import 'package:finan_app/features/dashboard/presentation/dashboard_page.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../features/auth/fake_auth_repository.dart';
import '../features/loans/presentation/loan_ui_harness.dart';

void main() {
  testWidgets('a cloud that failed to start opens no database until a retry works', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    var databases = 0;
    final results = [CloudStart.failed, CloudStart.ready];
    await tester.pumpWidget(
      AppStart(
        initial: CloudStart.failed,
        retry: () async => results.removeAt(0),
        overrides: [
          appDatabaseProvider.overrideWith((ref) {
            databases++;
            return h.f.db;
          }),
          clockProvider.overrideWithValue(h.f.clock),
          connectivityMonitorProvider.overrideWithValue(null),
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        ],
      ),
    );
    await tester.pumpAndSettle();
    final retry = find.byKey(const ValueKey('start-retry'));
    expect(find.textContaining('No pudimos abrir tu sesión'), findsOneWidget);
    expect(find.byType(FinanApp), findsNothing);
    expect(databases, 0);

    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(retry, findsOneWidget);
    expect(databases, 0);

    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(find.byType(WelcomePage), findsOneWidget);
    await h.dispose();
  });

  testWidgets('a build without cloud opens the app on the local data', (tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    await tester.pumpWidget(
      AppStart(
        initial: CloudStart.off,
        retry: () async => CloudStart.off,
        overrides: [
          appDatabaseProvider.overrideWithValue(h.f.db),
          clockProvider.overrideWithValue(h.f.clock),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(DashboardPage), findsOneWidget);
    expect(
      ProviderScope.containerOf(tester.element(find.byType(FinanApp))).read(cloudEnabledProvider),
      isFalse,
    );
    await h.dispose();
  });
}
