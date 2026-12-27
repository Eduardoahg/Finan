import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:finan_app/app/app.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../loans/data/loan_fixture.dart';

/// Inicio lists loan accounts by type, but Cuentas hides them: tapping one
/// goes to Préstamos.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('a loan type opens the loans, an account type the accounts', (tester) async {
    final f = LoanFixture(DateTime(2026, 11, 20, 9));
    Future<T> run<T>(Future<T> body) async {
      T? value;
      var done = false;
      body.then((v) {
        value = v;
        done = true;
      }).ignore();
      for (var i = 0; i < 100 && !done; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(done, isTrue);
      return value as T;
    }

    final a = await run(f.newAccount('DOP'));
    await run(f.repo.create(f.draft(paymentAccountId: a.id, name: 'Moto')));

    tester.view.physicalSize = const Size(400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(f.db)],
        child: const FinanApp(),
      ),
    );
    await tester.pumpAndSettle();

    final loans = find.text('Préstamos por pagar');
    await tester.ensureVisible(loans);
    await tester.tap(loans);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Préstamos'), findsOneWidget);
    expect(find.text('Moto'), findsWidgets);

    await tester.pumpWidget(const SizedBox());
    await run(f.close());
  });
}
