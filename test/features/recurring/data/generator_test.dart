import 'package:drift/drift.dart' show Value;
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/recurring/domain/pending_occurrence.dart';
import 'package:finan_app/features/recurring/domain/recurring_repository.dart';
import 'package:finan_app/features/recurring/domain/recurring_rule.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:flutter_test/flutter_test.dart';

import 'recurring_fixture.dart';

void main() {
  late RecurringFixture f;

  setUp(() => f = RecurringFixture(DateTime(2026, 12, 10, 8)));
  tearDown(() => f.close());

  test('correr dos veces no duplica', () async {
    final acc = await f.newAccount('DOP');
    final rule = ok(await f.repo.save(f.draft(acc.id, startOn: '2026-11-05')));
    final first = await f.repo.runGenerator();
    final second = await f.repo.runGenerator();
    expect(first.posted, 2);
    expect(second.posted, 0);
    final txs = await f.allTransactions();
    expect(txs.map((t) => t.recurringDueOn), ['2026-11-05', '2026-12-05']);
    expect(txs.every((t) => t.origin == 'recurring' && t.recurringRuleId == rule.id), isTrue);
    expect(txs.first.occurredOn, '2026-11-05');
  });

  test('dos runGenerator en paralelo no duplican', () async {
    final acc = await f.newAccount('DOP');
    ok(await f.repo.save(f.draft(acc.id, startOn: '2026-11-05')));
    final reports = await Future.wait([f.repo.runGenerator(), f.repo.runGenerator()]);
    expect(reports.fold<int>(0, (a, GeneratorReport r) => a + r.posted), 2);
    expect(await f.allTransactions(), hasLength(2));
  });

  test('una regla corrupta no detiene a las demás', () async {
    final acc = await f.newAccount('DOP');
    final broken = ok(await f.repo.save(f.draft(acc.id, startOn: '2026-11-05')));
    await f.db.customStatement('PRAGMA ignore_check_constraints = ON');
    await f.db.customStatement("UPDATE recurring_rules SET kind = 'bogus' WHERE id = ?", [
      broken.id,
    ]);
    await f.db.customStatement('PRAGMA ignore_check_constraints = OFF');
    final good = ok(await f.repo.save(f.draft(acc.id, startOn: '2026-11-05')));

    final report = await f.repo.runGenerator();

    expect(report.posted, 2);
    final txs = await f.allTransactions();
    expect(txs.every((t) => t.recurringRuleId == good.id), isTrue);
  });

  test('transaccion generada borrada no se recrea', () async {
    final acc = await f.newAccount('DOP');
    final rule = ok(await f.repo.save(f.draft(acc.id, startOn: '2026-12-05')));
    await f.repo.runGenerator();
    final tx = (await f.allTransactions()).single;
    ok(await f.txs.delete(tx.id));

    await f.repo.runGenerator();
    expect(await f.allTransactions(), hasLength(1));
    expect((await f.repo.getById(rule.id))!.occurrenceCount, 1);
  });

  test('editar un movimiento generado conserva el vinculo y no se duplica', () async {
    final acc = await f.newAccount('DOP');
    final rule = ok(await f.repo.save(f.draft(acc.id, startOn: '2026-11-05')));
    await f.repo.runGenerator();
    final tx = (await f.allTransactions()).first;
    // Same shape as the transaction form: no recurring fields.
    ok(
      await f.txs.save(
        TransactionDraft(
          id: tx.id,
          kind: TransactionKind.expense,
          accountId: acc.id,
          amountMinor: 2500,
          occurredAt: DateTime(2026, 11, 5, 12),
        ),
      ),
    );
    final edited = (await f.txs.getById(tx.id))!;
    expect(edited.amountMinor, 2500);
    expect(edited.recurringRuleId, rule.id);
    expect(edited.recurringDueOn, '2026-11-05');
    expect(edited.origin, TransactionOrigin.recurring);

    ok(await f.repo.save(f.draft(acc.id, startOn: '2026-11-05').copyWith(id: rule.id)));
    expect((await f.repo.getById(rule.id))!.nextDueOn, '2027-01-05');
    await f.repo.runGenerator();
    final txs = await f.allTransactions();
    expect(txs.where((t) => t.recurringDueOn == '2026-11-05'), hasLength(1));
    expect(txs, hasLength(2));
  });

  test('violacion UNIQUE avanza la regla sin duplicar', () async {
    final acc = await f.newAccount('DOP');
    final rule = ok(await f.repo.save(f.draft(acc.id, startOn: '2026-12-05')));
    // A deleted row already occupies the occurrence (e.g. synced from another device).
    ok(
      await f.txs.save(
        TransactionDraft(
          kind: TransactionKind.expense,
          accountId: acc.id,
          amountMinor: 1,
          occurredAt: DateTime(2026, 12, 5, 12),
          origin: TransactionOrigin.recurring,
          recurringRuleId: rule.id,
          recurringDueOn: '2026-12-05',
        ),
      ),
    );
    final report = await f.repo.runGenerator();
    expect(report.posted, 0);
    expect(await f.allTransactions(), hasLength(1));
    final after = (await f.repo.getById(rule.id))!;
    expect(after.nextDueOn, '2027-01-05');
    expect(after.occurrenceCount, 1);
  });

  test('tope 60 con regla diaria de 90 dias atrasada: 60 y luego 30', () async {
    final acc = await f.newAccount('DOP');
    // 2026-09-12 .. 2026-12-10 = 90 days.
    ok(
      await f.repo.save(
        f.draft(acc.id, startOn: '2026-09-12', frequency: RecurrenceFrequency.daily),
      ),
    );
    expect((await f.repo.runGenerator()).posted, 60);
    expect(await f.allTransactions(), hasLength(60));
    expect((await f.repo.runGenerator()).posted, 30);
    expect(await f.allTransactions(), hasLength(90));
    expect((await f.repo.runGenerator()).posted, 0);
  });

  test(
    'USD sin tasa: pendiente missingRate, nada registrado, sin filas en exchange_rates',
    () async {
      final usd = await f.newAccount('USD');
      ok(await f.repo.save(f.draft(usd.id, startOn: '2026-12-05')));
      final report = await f.repo.runGenerator();
      expect(report.posted, 0);
      expect(report.blocked, 1);
      expect(await f.allTransactions(), isEmpty);
      expect(await f.db.select(f.db.exchangeRates).get(), isEmpty);
      final pending = await f.repo.watchPending().first;
      expect(pending.single.reason, PendingReason.missingRate);
      expect(pending.single.dueOn, '2026-12-05');
    },
  );

  test('USD con tasa vigente se registra con tasa y base', () async {
    final usd = await f.newAccount('USD');
    await f.addRate('2026-12-01', 6000000000); // 60.00
    ok(await f.repo.save(f.draft(usd.id, startOn: '2026-12-05')));
    expect((await f.repo.runGenerator()).posted, 1);
    final tx = (await f.allTransactions()).single;
    expect(tx.fxRateE8, 6000000000);
    expect(tx.baseAmountMinor, 60000);
    expect(await f.db.select(f.db.exchangeRates).get(), hasLength(1));
  });

  test('tasa de 31 dias: staleRate; de 30 dias: se registra', () async {
    final usd = await f.newAccount('USD');
    await f.addRate('2026-11-04', 6000000000); // 31 days before 2026-12-05
    ok(await f.repo.save(f.draft(usd.id, startOn: '2026-12-05')));
    await f.repo.runGenerator();
    expect((await f.repo.watchPending().first).single.reason, PendingReason.staleRate);

    final usd2 = await f.newAccount('USD');
    await f.addRate('2026-11-05', 6100000000); // 30 days before
    ok(await f.repo.save(f.draft(usd2.id, startOn: '2026-12-05')));
    // The fresher rate also unblocks the first rule on retry.
    expect((await f.repo.runGenerator()).posted, 2);
    expect(await f.repo.watchPending().first, isEmpty);
  });

  test('transfer entre monedas sin toAmountMinor: missingToAmount', () async {
    final usd = await f.newAccount('USD');
    final dop = await f.newAccount('DOP');
    await f.addRate('2026-12-01', 6000000000);
    ok(
      await f.repo.save(
        f.draft(usd.id, kind: TransactionKind.transfer, toAccountId: dop.id, startOn: '2026-12-05'),
      ),
    );
    await f.repo.runGenerator();
    expect((await f.repo.watchPending().first).single.reason, PendingReason.missingToAmount);
    expect(await f.allTransactions(), isEmpty);
  });

  test('cuenta archivada: accountArchived, un solo item tras 3 ejecuciones', () async {
    final acc = await f.newAccount('DOP');
    ok(await f.repo.save(f.draft(acc.id, startOn: '2026-11-05')));
    ok(await f.accounts.setArchived(acc.id, archived: true));
    await f.repo.runGenerator();
    await f.repo.runGenerator();
    final last = await f.repo.runGenerator();
    expect(last.blocked, 1);
    final pending = await f.repo.watchPending().first;
    expect(pending, hasLength(1));
    expect(pending.single.reason, PendingReason.accountArchived);
    expect(pending.single.dueOn, '2026-11-05');
    expect(await f.allTransactions(), isEmpty);
    expect(await f.notices(), hasLength(1));

    // Unarchiving lets the generator catch up and resolve the item.
    ok(await f.accounts.setArchived(acc.id, archived: false));
    expect((await f.repo.runGenerator()).posted, 2);
    expect(await f.repo.watchPending().first, isEmpty);
  });

  test('categoria borrada: categoryMissing', () async {
    final acc = await f.newAccount('DOP');
    await f.db
        .into(f.db.categories)
        .insert(
          CategoriesCompanion.insert(
            id: 'cat-1',
            createdAt: 1,
            updatedAt: 1,
            kind: 'expense',
            name: 'Ocio',
            deletedAt: const Value(5),
          ),
        );
    ok(await f.repo.save(f.draft(acc.id, startOn: '2026-12-05').copyWith(categoryId: 'cat-1')));
    await f.repo.runGenerator();
    expect((await f.repo.watchPending().first).single.reason, PendingReason.categoryMissing);
  });

  test('regla ask: nada registrado, pendiente awaitingConfirmation', () async {
    final acc = await f.newAccount('DOP');
    ok(await f.repo.save(f.draft(acc.id, startOn: '2026-11-05', mode: RecurringMode.ask)));
    final report = await f.repo.runGenerator();
    expect(report.posted, 0);
    expect(await f.allTransactions(), isEmpty);
    final pending = await f.repo.watchPending().first;
    expect(pending.map((p) => p.dueOn), ['2026-11-05', '2026-12-05']);
    expect(pending.every((p) => p.reason == PendingReason.awaitingConfirmation), isTrue);
    await f.repo.runGenerator();
    expect(await f.repo.watchPending().first, hasLength(2));
  });

  test('post y skip avanzan nextDueOn', () async {
    final acc = await f.newAccount('DOP');
    final rule = ok(
      await f.repo.save(f.draft(acc.id, startOn: '2026-11-05', mode: RecurringMode.ask)),
    );
    await f.repo.runGenerator();

    final id = ok(await f.repo.post(rule.id, '2026-11-05'));
    expect(id, isNotEmpty);
    var current = (await f.repo.getById(rule.id))!;
    expect(current.nextDueOn, '2026-12-05');
    expect(current.occurrenceCount, 1);

    ok(await f.repo.skip(rule.id, '2026-12-05'));
    current = (await f.repo.getById(rule.id))!;
    expect(current.nextDueOn, '2027-01-05');
    expect(current.occurrenceCount, 2);
    expect(await f.allTransactions(), hasLength(1));
    expect(await f.repo.watchPending().first, isEmpty);

    // Already processed: no-op, no duplicate.
    expect(ok(await f.repo.post(rule.id, '2026-11-05')), isEmpty);
    expect(await f.allTransactions(), hasLength(1));
  });

  test('post con edited distinto guarda el monto editado', () async {
    final acc = await f.newAccount('DOP');
    final rule = ok(
      await f.repo.save(f.draft(acc.id, startOn: '2026-12-05', mode: RecurringMode.ask)),
    );
    await f.repo.runGenerator();
    ok(
      await f.repo.post(
        rule.id,
        '2026-12-05',
        edited: TransactionDraft(
          kind: TransactionKind.expense,
          accountId: acc.id,
          amountMinor: 2500,
          occurredAt: DateTime(2026, 12, 7, 12),
        ),
      ),
    );
    final tx = (await f.allTransactions()).single;
    expect(tx.amountMinor, 2500);
    expect(tx.recurringRuleId, rule.id);
    expect(tx.recurringDueOn, '2026-12-05');
    expect(tx.origin, 'recurring');
    expect(tx.occurredOn, '2026-12-07');
  });

  test('items pendientes vencen a los 47 dias: se saltan con resolution expired', () async {
    final acc = await f.newAccount('DOP');
    final rule = ok(
      await f.repo.save(f.draft(acc.id, startOn: '2026-12-05', mode: RecurringMode.ask)),
    );
    await f.repo.runGenerator();
    // enteredOn 2026-12-10; expires 2026-12-10 + 47 days at 09:00 = 2027-01-26 09:00.
    f.clock.current = DateTime(2027, 1, 26, 8);
    expect((await f.repo.runGenerator()).expired, 0);
    f.clock.current = DateTime(2027, 1, 26, 9, 1);
    final report = await f.repo.runGenerator();
    expect(report.expired, 1);
    final skipped = await f.repo.watchAutoSkipped().first;
    expect(skipped.single.dueOn, '2026-12-05');
    expect((await f.repo.getById(rule.id))!.occurrenceCount, 1);
    expect(await f.allTransactions(), isEmpty);
  });

  group('orden cronologico', () {
    Future<String> askRule() async {
      final acc = await f.newAccount('DOP');
      final rule = ok(
        await f.repo.save(f.draft(acc.id, startOn: '2026-11-05', mode: RecurringMode.ask)),
      );
      await f.repo.runGenerator(); // items 2026-11-05 and 2026-12-05
      return rule.id;
    }

    test('post del 2do item ask: Err y nada escrito', () async {
      final id = await askRule();
      final r = await f.repo.post(id, '2026-12-05');
      expect(r, isA<Err<String>>());
      expect((r as Err<String>).failure, isA<ValidationFailure>());
      expect(await f.allTransactions(), isEmpty);
      final rule = (await f.repo.getById(id))!;
      expect(rule.nextDueOn, '2026-11-05');
      expect(rule.occurrenceCount, 0);
      expect(await f.repo.watchPending().first, hasLength(2));
    });

    test('skip del 2do item ask: Err y el item sigue abierto', () async {
      final id = await askRule();
      expect(await f.repo.skip(id, '2026-12-05'), isA<Err<void>>());
      expect(await f.repo.watchPending().first, hasLength(2));
      expect((await f.repo.getById(id))!.nextDueOn, '2026-11-05');
    });

    test('resolver en orden: skip del 1ro y post del 2do', () async {
      final id = await askRule();
      ok(await f.repo.skip(id, '2026-11-05'));
      expect(ok(await f.repo.post(id, '2026-12-05')), isNotEmpty);
      final rule = (await f.repo.getById(id))!;
      expect(rule.nextDueOn, '2027-01-05');
      expect(rule.occurrenceCount, 2);
      expect(await f.repo.watchPending().first, isEmpty);
    });

    test(
      'reanudar con 3 fechas pausadas: skip del 1ro, el generador no autopublica la saltada',
      () async {
        final acc = await f.newAccount('DOP');
        final rule = ok(
          await f.repo.save(
            f.draft(acc.id, startOn: '2026-12-05', frequency: RecurrenceFrequency.weekly),
          ),
        );
        ok(await f.repo.pause(rule.id));
        f.clock.current = DateTime(2026, 12, 20, 9);
        ok(await f.repo.resume(rule.id));
        ok(await f.repo.skip(rule.id, '2026-12-05'));
        expect((await f.repo.runGenerator()).posted, 0);
        expect(await f.allTransactions(), isEmpty);
        final current = (await f.repo.getById(rule.id))!;
        expect(current.nextDueOn, '2026-12-12');
        expect(current.occurrenceCount, 1);
        expect((await f.repo.watchPending().first).map((p) => p.dueOn), [
          '2026-12-12',
          '2026-12-19',
        ]);
      },
    );

    test('editar el calendario cierra el item de una fecha que ya no existe', () async {
      final id = await askRule();
      final acc = (await f.repo.getById(id))!.accountId;
      // Quarterly from 2026-11-05: 2026-12-05 is no longer an occurrence.
      ok(
        await f.repo.save(
          f
              .draft(acc, startOn: '2026-11-05', mode: RecurringMode.ask)
              .copyWith(
                id: id,
                schedule: const RecurringSchedule(
                  frequency: RecurrenceFrequency.monthly,
                  interval: 3,
                  startOn: '2026-11-05',
                ),
              ),
        ),
      );
      final pending = await f.repo.watchPending().first;
      expect(pending.map((p) => p.dueOn), ['2026-11-05']);
      final closed = (await f.notices()).singleWhere((n) => n.dueOn == '2026-12-05');
      expect(closed.resolution, 'skipped');
    });
  });
}
