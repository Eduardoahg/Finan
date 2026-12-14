import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../loans/data/loan_fixture.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late LoanFixture f;
  setUp(() => f = LoanFixture(DateTime(2026, 12, 15, 9)));
  tearDown(() => f.close());

  Future<void> category(String id, String kind) => f.db
      .into(f.db.categories)
      .insert(
        CategoriesCompanion.insert(
          id: id,
          createdAt: 1,
          updatedAt: 1,
          kind: kind,
          name: 'Cat $id',
        ),
      );

  Future<void> tx(String accountId, TransactionKind kind, String cat, DateTime on) async {
    f.clock.current = on;
    ok(
      await f.txs.save(
        TransactionDraft(
          kind: kind,
          accountId: accountId,
          amountMinor: 100,
          occurredAt: on,
          categoryId: cat,
        ),
      ),
    );
  }

  test('distinct, latest first, skips deleted and other kinds', () async {
    final acc = await f.newAccount('DOP');
    for (final id in ['A', 'B', 'C']) {
      await category(id, 'expense');
    }
    await category('D', 'income');
    await tx(acc.id, TransactionKind.expense, 'A', DateTime(2026, 12, 1));
    await tx(acc.id, TransactionKind.expense, 'B', DateTime(2026, 12, 2));
    await tx(acc.id, TransactionKind.expense, 'A', DateTime(2026, 12, 3));
    await tx(acc.id, TransactionKind.expense, 'C', DateTime(2026, 12, 4));
    await tx(acc.id, TransactionKind.income, 'D', DateTime(2026, 12, 5));
    final cRow = await (f.db.select(f.db.transactions)..where((t) => t.categoryId.equals('C')))
        .getSingle();
    ok(await f.txs.delete(cRow.id));

    expect(await f.txs.watchRecentCategoryIds(TransactionKind.expense).first, ['A', 'B']);
    expect(await f.txs.watchRecentCategoryIds(TransactionKind.expense, limit: 1).first, ['A']);
    expect(await f.txs.watchRecentCategoryIds(TransactionKind.income).first, ['D']);
  });
}
