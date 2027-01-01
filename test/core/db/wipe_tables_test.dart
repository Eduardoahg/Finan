import 'dart:convert';
import 'dart:io';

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

  test('leaves nothing of the rows readable in the file', () async {
    final dir = Directory.systemTemp.createTempSync('finan_wipe');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/wipe.sqlite');
    bool readable() => dir.listSync().whereType<File>().any(
      (f) => latin1.decode(f.readAsBytesSync()).contains('MarcaPrivada'),
    );
    AppDatabase open() => AppDatabase(NativeDatabase(file), seeder: const Seeder.none());

    var db = open();
    for (var i = 0; i < 200; i++) {
      await db
          .into(db.accounts)
          .insert(
            AccountsCompanion.insert(
              id: 'acc$i',
              createdAt: 1,
              updatedAt: 1,
              name: 'MarcaPrivada $i',
              type: 'cash',
              currencyCode: 'DOP',
              openingDate: '2026-01-01',
            ),
          );
    }
    // Rows deleted before the wipe leave their text behind too.
    await (db.delete(db.accounts)..where((a) => a.id.isIn(['acc1', 'acc2']))).go();
    await db.close();
    expect(readable(), isTrue, reason: 'the check must be able to find it');

    db = open();
    await wipeAllTables(db);
    await db.close();
    expect(readable(), isFalse);
  });
}
