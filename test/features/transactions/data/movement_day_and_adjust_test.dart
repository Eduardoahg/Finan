import 'package:drift/drift.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/utils/dates.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../loans/data/loan_fixture.dart';

void main() {
  late LoanFixture f;
  setUp(() => f = LoanFixture(DateTime(2026, 11, 20, 9)));
  tearDown(() => f.close());

  Future<TransactionEntry> income(String accountId, int amount) async => ok(
    await f.txs.save(
      TransactionDraft(
        kind: TransactionKind.income,
        accountId: accountId,
        amountMinor: amount,
        occurredAt: DateTime(2026, 11, 20, 9),
      ),
    ),
  );

  test('a movement saved in another time zone stays on its day', () async {
    final a = await f.newAccount('DOP');
    final tx = await income(a.id, 500);
    // The clock of this device is on the day before.
    await (f.db.update(f.db.transactions)..where((t) => t.id.equals(tx.id))).write(
      const TransactionsCompanion(occurredOn: Value('2026-11-21')),
    );
    final read = (await f.txs.getById(tx.id))!;
    expect(LocalDates.format(read.occurredAt), '2026-11-21');
    expect(read.occurredAt.hour, 9);
  });

  test('the adjustment counts what arrived while the dialog was open', () async {
    final a = await f.newAccount('DOP');
    await income(a.id, 500);
    // Shown 5.00; a sync adds 3.00 before the user confirms 6.00.
    await income(a.id, 300);
    ok(await f.txs.adjustBalance(accountId: a.id, targetMinor: 600, when: DateTime(2026, 11, 20)));
    expect((await f.accounts.watchAccount(a.id).first)!.balanceMinor, 600);
  });

  test('days between dates are calendar days', () {
    expect(LocalDates.daysBetween(DateTime(2026, 3, 7, 23), DateTime(2026, 3, 8, 1)), 1);
    expect(LocalDates.daysBetween(DateTime(2026, 3, 8), DateTime(2026, 3, 7)), -1);
    expect(LocalDates.relative(DateTime(2026, 3, 7), DateTime(2026, 3, 8, 12)), 'Ayer');
  });
}
