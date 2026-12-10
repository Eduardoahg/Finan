import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/features/recurring/presentation/recurring_runner.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../data/recurring_fixture.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  /// Runs a DB call while pumping the fake clock until it completes
  /// (Drift timers live in the test zone; `runAsync` would hang).
  Future<T> query<T>(WidgetTester tester, Future<T> Function() body) async {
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

  Future<RecurringFixture> pumpRunner(WidgetTester tester) async {
    final f = RecurringFixture(DateTime(2026, 12, 10, 8));
    final acc = await query(tester, () => f.newAccount('DOP'));
    await query(
      tester,
      () async => ok(
        await f.repo.save(f.draft(acc.id, startOn: '2026-01-05', maxOccurrences: 1)),
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(f.db)],
        child: const Directionality(
          textDirection: TextDirection.ltr,
          child: RecurringRunner(child: SizedBox()),
        ),
      ),
    );
    return f;
  }

  Future<void> dispose(WidgetTester tester, RecurringFixture f) async {
    await tester.pumpWidget(const SizedBox());
    await query(tester, f.close);
  }

  testWidgets('al abrir la app con regla autoPost vencida aparece la transaccion', (tester) async {
    final f = await pumpRunner(tester);
    await tester.pump(const Duration(milliseconds: 100));
    final txs = await query(tester, f.allTransactions);
    expect(txs, hasLength(1));
    expect(txs.single.origin, 'recurring');
    await dispose(tester, f);
  });

  testWidgets('resumed dispara otra ejecucion sin duplicar', (tester) async {
    final f = await pumpRunner(tester);
    await tester.pump(const Duration(milliseconds: 100));
    expect(await query(tester, f.allTransactions), hasLength(1));

    // A rule that becomes due after startup is picked up on resume.
    final acc = await query(tester, () => f.newAccount('DOP'));
    await query(
      tester,
      () async => ok(
        await f.repo.save(f.draft(acc.id, startOn: '2026-02-05', maxOccurrences: 1)),
      ),
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(milliseconds: 100));
    expect(await query(tester, f.allTransactions), hasLength(2));

    // Resuming again posts nothing new.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(milliseconds: 100));
    expect(await query(tester, f.allTransactions), hasLength(2));
    await dispose(tester, f);
  });

  testWidgets('quita el observer al desmontar', (tester) async {
    final f = await pumpRunner(tester);
    await tester.pump(const Duration(milliseconds: 100));
    await dispose(tester, f);
    // Would throw on a disposed state / closed DB if still observing.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(milliseconds: 100));
  });
}
