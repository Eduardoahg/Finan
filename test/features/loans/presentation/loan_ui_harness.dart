import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:finan_app/app/app.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../data/loan_fixture.dart';

/// Shared setup for loan widget tests (real in-memory DB, fake clock 2026-12-10).
class LoanUiHarness {
  LoanUiHarness(this.tester) {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  }

  final WidgetTester tester;
  late final LoanFixture f;

  /// Runs a DB call while pumping the fake clock until it completes.
  Future<T> query<T>(Future<T> Function() body) async {
    T? value;
    var done = false;
    body().then((v) {
      value = v;
      done = true;
    }).ignore();
    for (var i = 0; i < 50 && !done; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(done, isTrue);
    return value as T;
  }

  Future<void> start({Size size = const Size(500, 1600)}) async {
    f = LoanFixture(DateTime(2026, 12, 10, 8));
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> mount() async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(f.db),
          clockProvider.overrideWithValue(f.clock),
        ],
        child: const FinanApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<Loan> create(LoanDraft d) async => ok(await query(() => f.repo.create(d)));

  Future<void> openLoans() async {
    await tester.tap(find.text('Más'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Otras opciones'));
    await tester.pumpAndSettle();
    // The last one: a wide window also has it in the sidebar.
    await tester.tap(find.text('Préstamos').last);
    await tester.pumpAndSettle();
  }

  Future<void> dispose() async {
    await tester.pumpWidget(const SizedBox());
    await query(f.close);
  }
}
