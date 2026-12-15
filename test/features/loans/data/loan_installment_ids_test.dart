import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/utils/deterministic_ids.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:flutter_test/flutter_test.dart';

import 'loan_fixture.dart';

/// Same sequence on every instance: two "devices" produce the same ids.
class _CountingIds extends IdGenerator {
  int _n = 0;

  @override
  String next() => '00000000-0000-4000-8000-${(++_n).toString().padLeft(12, '0')}';
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late LoanFixture f;

  setUp(() => f = LoanFixture(DateTime(2026, 12, 10, 9)));
  tearDown(() => f.close());

  test('regenerating a schedule keeps ids per seq and tombstones removed seqs', () async {
    final pay = await f.newAccount('DOP');
    final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id)));
    final before = await f.installments(loan.id);
    expect(before, hasLength(12));

    f.clock.current = f.clock.current.add(const Duration(minutes: 5));
    ok(await f.repo.update(f.draft(paymentAccountId: pay.id, termCount: 10).copyWith(id: loan.id)));

    final after = await f.installments(loan.id);
    expect(after, hasLength(12), reason: 'no row is physically deleted');
    for (final r in after) {
      expect(r.id, DeterministicIds.installment(loan.id, r.seq));
      expect(r.syncState, 1);
      if (r.seq <= 10) {
        expect(r.deletedAt, isNull);
      } else {
        expect(r.deletedAt, isNotNull);
      }
    }
    expect(
      after.where((r) => r.seq <= 10).every((r) => r.updatedAt > before.first.updatedAt),
      isTrue,
    );

    // A seq that comes back revives the same row, never a second one.
    f.clock.current = f.clock.current.add(const Duration(minutes: 5));
    ok(await f.repo.update(f.draft(paymentAccountId: pay.id).copyWith(id: loan.id)));
    final back = await f.installments(loan.id);
    expect(back, hasLength(12));
    expect(back.every((r) => r.deletedAt == null), isTrue);
  });

  test('two databases regenerating the same loan produce the same installment ids', () async {
    final a = LoanFixture(DateTime(2026, 12, 10, 9), ids: _CountingIds());
    final b = LoanFixture(DateTime(2026, 12, 10, 9), ids: _CountingIds());
    addTearDown(a.close);
    addTearDown(b.close);
    final accA = await a.newAccount('DOP');
    final accB = await b.newAccount('DOP');
    final loanA = ok(await a.repo.create(a.draft(paymentAccountId: accA.id)));
    final loanB = ok(await b.repo.create(b.draft(paymentAccountId: accB.id)));
    expect(loanA.id, loanB.id, reason: 'same loan id on both devices');

    for (final x in [a, b]) {
      x.clock.current = x.clock.current.add(const Duration(minutes: 5));
    }
    ok(await a.repo.update(a.draft(paymentAccountId: accA.id, termCount: 10).copyWith(id: loanA.id)));
    ok(await b.repo.update(b.draft(paymentAccountId: accB.id, termCount: 10).copyWith(id: loanB.id)));

    Future<Set<String>> ids(LoanFixture x, String loanId) async => {
      for (final r in await x.installments(loanId)) r.id,
    };
    expect(await ids(a, loanA.id), await ids(b, loanB.id));
    expect(await ids(a, loanA.id), hasLength(12));
  });

  test('payments keep pointing at the same installment after regeneration', () async {
    final pay = await f.newAccount('DOP');
    final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id)));
    final inst3 = DeterministicIds.installment(loan.id, 3);
    final inst11 = DeterministicIds.installment(loan.id, 11);
    // Tombstoned payments (an undone payment) are the only ones that may
    // coexist with a terms rewrite.
    for (final (id, inst) in [('p3', inst3), ('p11', inst11)]) {
      await f.db
          .into(f.db.loanPayments)
          .insert(
            LoanPaymentsCompanion.insert(
              id: id,
              createdAt: 1,
              updatedAt: 1,
              loanId: loan.id,
              paidOn: '2026-12-02',
              kind: 'installment',
              installmentId: Value(inst),
              deletedAt: const Value(2),
            ),
          );
    }
    f.clock.current = f.clock.current.add(const Duration(minutes: 5));
    ok(await f.repo.update(f.draft(paymentAccountId: pay.id, termCount: 10).copyWith(id: loan.id)));

    final pays = await f.db.select(f.db.loanPayments).get();
    expect({for (final p in pays) p.id: p.installmentId}, {'p3': inst3, 'p11': inst11});
    final installments = {for (final r in await f.installments(loan.id)) r.id: r};
    expect(installments[inst3]!.deletedAt, isNull);
    expect(installments[inst11]!.deletedAt, isNotNull);
  });
}
