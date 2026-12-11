import 'package:drift/drift.dart' show Value;
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/recurring/domain/pending_occurrence.dart';
import 'package:finan_app/features/recurring/domain/recurring_rule.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:flutter_test/flutter_test.dart';

import 'recurring_fixture.dart';

void main() {
  late RecurringFixture f;

  setUp(() => f = RecurringFixture(DateTime(2026, 12, 10, 8)));
  tearDown(() => f.close());

  test('alta calcula nextDueOn', () async {
    final acc = await f.newAccount('DOP');
    final rule = ok(await f.repo.save(f.draft(acc.id, startOn: '2026-12-15')));
    expect(rule.nextDueOn, '2026-12-15');
    expect(rule.occurrenceCount, 0);
    expect(rule.status, RecurringStatus.active);
    expect(rule.currencyCode, 'DOP');
    expect((await f.repo.getById(rule.id))?.name, 'Netflix');
  });

  test('createFromTransaction vincula y no duplica al correr generador', () async {
    final acc = await f.newAccount('DOP');
    final tx = ok(
      await f.txs.save(
        TransactionDraft(
          kind: TransactionKind.expense,
          accountId: acc.id,
          amountMinor: 1000,
          occurredAt: DateTime(2026, 12, 5, 10),
        ),
      ),
    );
    final rule = ok(
      await f.repo.createFromTransaction(tx.id, f.draft(acc.id, startOn: '2026-12-05')),
    );
    expect(rule.occurrenceCount, 1);
    expect(rule.nextDueOn, '2027-01-05');
    final linked = (await f.txs.getById(tx.id))!;
    expect(linked.recurringRuleId, rule.id);
    expect(linked.recurringDueOn, '2026-12-05');

    final report = await f.repo.runGenerator();
    expect(report.posted, 0);
    expect(await f.allTransactions(), hasLength(1));
  });

  test('createFromTransaction rechaza un movimiento de préstamo', () async {
    final acc = await f.newAccount('DOP');
    final tx = ok(
      await f.txs.save(
        TransactionDraft(
          kind: TransactionKind.expense,
          accountId: acc.id,
          amountMinor: 1000,
          occurredAt: DateTime(2026, 12, 5, 10),
        ),
      ),
    );
    await f.db.customStatement(
      'INSERT INTO loans (id, created_at, updated_at, name, direction, account_id, '
      'principal_minor, currency_code, interest_rate_bp, interest_method, start_on, '
      "frequency) VALUES ('loan1', 1, 1, 'Prestamo', 'payable', '${acc.id}', 1000, "
      "'DOP', 0, 'none', '2026-12-01', 'monthly')",
    );
    await (f.db.update(
      f.db.transactions,
    )..where((t) => t.id.equals(tx.id))).write(const TransactionsCompanion(loanId: Value('loan1')));

    final r = await f.repo.createFromTransaction(tx.id, f.draft(acc.id, startOn: '2026-12-05'));

    expect(r, isA<Err<RecurringRule>>());
    final failure = (r as Err<RecurringRule>).failure;
    expect(failure, isA<ValidationFailure>());
    expect((failure as ValidationFailure).fieldErrors.keys, contains('loan'));
    expect((await f.txs.getById(tx.id))!.recurringRuleId, isNull);
  });

  test('editar calendario conserva occurrenceCount y recalcula nextDueOn', () async {
    final acc = await f.newAccount('DOP');
    final rule = ok(await f.repo.save(f.draft(acc.id, startOn: '2026-10-05')));
    await f.repo.runGenerator(); // posts Oct 5, Nov 5, Dec 5
    final posted = (await f.repo.getById(rule.id))!;
    expect(posted.occurrenceCount, 3);
    expect(posted.nextDueOn, '2027-01-05');

    final edited = ok(
      await f.repo.save(
        f
            .draft(acc.id, startOn: '2026-10-05', frequency: RecurrenceFrequency.weekly)
            .copyWith(id: rule.id),
      ),
    );
    expect(edited.occurrenceCount, 3);
    // Last resolved occurrence 2026-12-05; weekly from 2026-10-05 (a Monday).
    expect(edited.nextDueOn, '2026-12-07');
  });

  test('reactivar ended al subir maxOccurrences', () async {
    final acc = await f.newAccount('DOP');
    final rule = ok(await f.repo.save(f.draft(acc.id, startOn: '2026-11-05', maxOccurrences: 2)));
    await f.repo.runGenerator();
    final ended = (await f.repo.getById(rule.id))!;
    expect(ended.status, RecurringStatus.ended);
    expect(ended.nextDueOn, isNull);

    final reopened = ok(
      await f.repo.save(
        f.draft(acc.id, startOn: '2026-11-05', maxOccurrences: 4).copyWith(id: rule.id),
      ),
    );
    expect(reopened.status, RecurringStatus.active);
    expect(reopened.nextDueOn, '2027-01-05');
    expect(reopened.occurrenceCount, 2);
  });

  test('pausa -> reanudar: ocurrencias de la pausa en pendientes con reason paused', () async {
    final acc = await f.newAccount('DOP');
    final rule = ok(
      await f.repo.save(
        f.draft(acc.id, startOn: '2026-12-05', frequency: RecurrenceFrequency.weekly),
      ),
    );
    ok(await f.repo.pause(rule.id));
    expect((await f.repo.getById(rule.id))!.status, RecurringStatus.paused);

    f.clock.current = DateTime(2026, 12, 20, 9);
    expect((await f.repo.runGenerator()).posted, 0);
    expect(await f.allTransactions(), isEmpty);

    ok(await f.repo.resume(rule.id));
    final pending = await f.repo.watchPending().first;
    expect(pending.map((p) => p.dueOn), ['2026-12-05', '2026-12-12', '2026-12-19']);
    expect(pending.every((p) => p.reason == PendingReason.paused), isTrue);
    expect(pending.every((p) => p.enteredOn == '2026-12-20'), isTrue);

    // The generator must not auto-post what the pause parked.
    expect((await f.repo.runGenerator()).posted, 0);
    expect(await f.allTransactions(), isEmpty);
  });

  test('delete no borra transacciones', () async {
    final acc = await f.newAccount('DOP');
    final rule = ok(await f.repo.save(f.draft(acc.id, startOn: '2026-12-01')));
    await f.repo.runGenerator();
    expect(await f.allTransactions(), hasLength(1));

    ok(await f.repo.delete(rule.id));
    expect(await f.repo.getById(rule.id), isNull);
    expect(await f.repo.watchRules().first, isEmpty);
    final txs = await f.allTransactions();
    expect(txs, hasLength(1));
    expect(txs.single.deletedAt, isNull);
  });

  test('save rechaza datos inválidos', () async {
    final acc = await f.newAccount('DOP');
    final r = await f.repo.save(f.draft(acc.id, amountMinor: 0));
    expect(r, isA<Err<dynamic>>());
  });
}
