import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../loans/data/loan_fixture.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late LoanFixture f;
  setUp(() => f = LoanFixture(DateTime(2026, 12, 15, 9)));
  tearDown(() => f.close());

  /// Written at [minute], whatever day it is dated.
  Future<TransactionEntry> tx(
    Account account,
    int minute, {
    TransactionKind kind = TransactionKind.expense,
    TransactionOrigin origin = TransactionOrigin.manual,
    DateTime? on,
  }) async {
    f.clock.current = DateTime(2026, 12, 15, 9, minute);
    return ok(
      await f.txs.save(
        TransactionDraft(
          kind: kind,
          accountId: account.id,
          amountMinor: 100,
          occurredAt: on ?? DateTime(2026, 12, 15),
          origin: origin,
        ),
      ),
    );
  }

  test('the account last written to first, whatever the date of the movement', () async {
    final a = await f.newAccount('DOP');
    final b = await f.newAccount('DOP');
    expect(await f.txs.watchRecentAccountIds().first, isEmpty);
    await tx(a, 1);
    await tx(b, 2, on: DateTime(2026, 11, 1));
    expect(await f.txs.watchRecentAccountIds().first, [b.id, a.id]);
    await tx(a, 3);
    expect(await f.txs.watchRecentAccountIds().first, [a.id, b.id]);
  });

  test('only what the person wrote counts', () async {
    final a = await f.newAccount('DOP');
    final b = await f.newAccount('DOP');
    await tx(a, 1);
    await tx(b, 2, origin: TransactionOrigin.recurring);
    await tx(b, 3, origin: TransactionOrigin.importCsv);
    await tx(b, 4, kind: TransactionKind.adjustment);
    final deleted = await tx(b, 5);
    ok(await f.txs.delete(deleted.id));
    expect(await f.txs.watchRecentAccountIds().first, [a.id]);
  });
}
