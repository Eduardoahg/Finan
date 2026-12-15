import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/utils/deterministic_ids.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:flutter_test/flutter_test.dart';

import 'recurring_fixture.dart';

/// Same sequence on every instance: two "devices" produce the same ids.
class _CountingIds extends IdGenerator {
  int _n = 0;

  @override
  String next() => '00000000-0000-4000-8000-${(++_n).toString().padLeft(12, '0')}';
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late RecurringFixture a;
  late RecurringFixture b;

  setUp(() {
    a = RecurringFixture(DateTime(2026, 12, 10, 8), ids: _CountingIds());
    b = RecurringFixture(DateTime(2026, 12, 10, 8), ids: _CountingIds());
  });
  tearDown(() async {
    await a.close();
    await b.close();
  });

  test('an occurrence gets the deterministic id of (rule, dueOn)', () async {
    final acc = await a.newAccount('DOP');
    final rule = ok(await a.repo.save(a.draft(acc.id, startOn: '2026-11-05')));
    await a.repo.runGenerator();
    final txs = await a.allTransactions();
    expect(txs.map((t) => t.id), [
      DeterministicIds.occurrence(rule.id, '2026-11-05'),
      DeterministicIds.occurrence(rule.id, '2026-12-05'),
    ]);
  });

  test('an occurrence posted twice keeps one transaction', () async {
    final accA = await a.newAccount('DOP');
    final accB = await b.newAccount('DOP');
    final ruleA = ok(await a.repo.save(a.draft(accA.id, startOn: '2026-11-05')));
    final ruleB = ok(await b.repo.save(b.draft(accB.id, startOn: '2026-11-05')));
    expect(ruleA.id, ruleB.id, reason: 'same rule on both devices');

    await a.repo.runGenerator();
    // The first device's rows reach the second one before it generates.
    for (final row in await a.allTransactions()) {
      await b.db.into(b.db.transactions).insert(row);
    }
    final report = await b.repo.runGenerator();

    expect(report.posted, 0);
    final txs = await b.allTransactions();
    expect(txs, hasLength(2));
    expect(txs.map((t) => t.recurringDueOn), ['2026-11-05', '2026-12-05']);
    // The rule moved past the occurrences that already existed.
    final rule = await b.repo.getById(ruleB.id);
    expect(rule!.nextDueOn, '2027-01-05');
  });

  test('posting an occurrence whose id already exists creates no other row', () async {
    final acc = await a.newAccount('DOP');
    final rule = ok(await a.repo.save(a.draft(acc.id, startOn: '2026-12-05')));
    await a.repo.runGenerator();
    final before = await a.allTransactions();
    expect(before, hasLength(1));

    // The rule is rewound (e.g. by a sync) onto an occurrence already posted.
    await (a.db.update(a.db.recurringRules)..where((r) => r.id.equals(rule.id))).write(
      const RecurringRulesCompanion(nextDueOn: Value<String?>('2026-12-05'), status: Value('active')),
    );
    final report = await a.repo.runGenerator();

    expect(report.posted, 0);
    expect(await a.allTransactions(), hasLength(1));
  });
}
