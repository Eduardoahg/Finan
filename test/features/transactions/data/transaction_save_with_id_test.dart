import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/accounts/data/drift_account_repository.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/counterparties/data/drift_counterparty_repository.dart';
import 'package:finan_app/features/transactions/data/drift_transaction_repository.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:flutter_test/flutter_test.dart';

class _Clock extends Clock {
  @override
  DateTime now() => DateTime(2026, 12, 10, 9);

  @override
  int nowUtcMs() => now().toUtc().millisecondsSinceEpoch;
}

void main() {
  late AppDatabase db;
  late DriftTransactionRepository txs;
  late String accountId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    final clock = _Clock();
    final ids = IdGenerator();
    final accounts = DriftAccountRepository(db, clock, ids);
    txs = DriftTransactionRepository(db, clock, ids, DriftCounterpartyRepository(db, clock, ids));
    final saved = await accounts.save(
      Account(
        id: '',
        name: 'Cuenta',
        type: AccountType.checking,
        currencyCode: 'DOP',
        openingBalanceMinor: 0,
        openingDate: DateTime(2026, 1),
      ),
    );
    accountId = (saved as Ok<Account>).value.id;
  });
  tearDown(() => db.close());

  TransactionDraft draft(String? id, int amount) => TransactionDraft(
    id: id,
    kind: TransactionKind.expense,
    accountId: accountId,
    amountMinor: amount,
    occurredAt: DateTime(2026, 12, 5, 12),
    description: 'x',
  );

  test('save with an id and no row inserts with that id; a second save updates it', () async {
    const id = '11111111-1111-4111-8111-111111111111';
    expect(await txs.save(draft(id, 500)), isA<Ok<TransactionEntry>>());
    var rows = await db.select(db.transactions).get();
    expect(rows.map((r) => r.id), [id]);
    expect(rows.single.syncState, 1);

    expect(await txs.save(draft(id, 700)), isA<Ok<TransactionEntry>>());
    rows = await db.select(db.transactions).get();
    expect(rows, hasLength(1));
    expect(rows.single.amountMinor, 700);
  });

  test('save with the id of a deleted row still fails', () async {
    const id = '22222222-2222-4222-8222-222222222222';
    await txs.save(draft(id, 500));
    await (db.update(db.transactions)..where((t) => t.id.equals(id))).write(
      const TransactionsCompanion(deletedAt: Value(5)),
    );
    expect(await txs.save(draft(id, 600)), isA<Err<TransactionEntry>>());
  });
}
