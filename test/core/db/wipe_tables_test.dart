import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/seed.dart';
import 'package:finan_app/core/db/wipe_tables.dart';
import 'package:flutter_test/flutter_test.dart';

/// Runs on native what Web does to delete a database: it has no file to
/// remove there.
void main() {
  test('empties a database whose rows point to each other', () async {
    final db = AppDatabase(NativeDatabase.memory(), seeder: const Seeder(userId: 'u1'));
    addTearDown(db.close);
    await db
        .into(db.accounts)
        .insert(
          AccountsCompanion.insert(
            id: 'acc',
            createdAt: 1,
            updatedAt: 1,
            name: 'Cuenta',
            type: 'cash',
            currencyCode: 'DOP',
            openingDate: '2026-01-01',
          ),
        );
    await db
        .into(db.transactions)
        .insert(
          TransactionsCompanion.insert(
            id: 'tx',
            createdAt: 1,
            updatedAt: 1,
            kind: 'expense',
            occurredAt: 1,
            occurredOn: '2026-01-01',
            accountId: 'acc',
            amountMinor: 100,
            currencyCode: 'DOP',
            fxRateE8: 100000000,
            baseAmountMinor: 100,
            categoryId: Value((await db.select(db.categories).get()).last.id),
          ),
        );

    await wipeAllTables(db);

    for (final table in db.allTables) {
      expect(await db.select(table).get(), isEmpty, reason: table.actualTableName);
    }
  });
}
