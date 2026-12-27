// dart format width=80
// ignore_for_file: unused_local_variable, unused_import
import 'package:drift/drift.dart' hide isNull;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated/schema.dart';

import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;
import 'generated/schema_v8.dart' as v8;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  group('simple database migrations', () {
    // These simple tests verify all possible schema updates with a simple (no
    // data) migration. This is a quick way to ensure that written database
    // migrations properly alter the schema.
    const versions = GeneratedHelper.versions;
    for (final (i, fromVersion) in versions.indexed) {
      group('from $fromVersion', () {
        for (final toVersion in versions.skip(i + 1)) {
          test('to $toVersion', () async {
            final schema = await verifier.schemaAt(fromVersion);
            final db = AppDatabase(schema.newConnection());
            await verifier.migrateAndValidate(db, toVersion);
            await db.close();
          });
        }
      });
    }
  });

  test(
    'v8 to v9 keeps pending items and accepts notification source',
    () async {
      final schema = await verifier.schemaAt(8);
      final oldDb = v8.DatabaseAtV8(schema.newConnection());
      await oldDb.customStatement(
        'INSERT INTO pending_items (id, source, payload_json, confidence_bp, '
        "dedupe_hash, created_at) VALUES ('p1', 'paste', '{}', 100, 'h', 5)",
      );
      await oldDb.close();

      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 9);
      final rows = await db.customSelect('SELECT * FROM pending_items').get();
      expect(rows, hasLength(1));
      expect(rows.single.read<String>('id'), 'p1');
      expect(rows.single.read<String>('source'), 'paste');
      expect(rows.single.read<String?>('raw_text'), isNull);
      expect(rows.single.read<String?>('source_label'), isNull);
      await db.customStatement(
        'INSERT INTO pending_items (id, source, payload_json, confidence_bp, '
        'dedupe_hash, created_at, raw_text, source_label) VALUES '
        "('p2', 'notification', '', 0, 'h2', 6, 'x', 'Banco')",
      );
      final idx = await db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'index' AND tbl_name = 'pending_items'",
          )
          .get();
      final names = idx.map((r) => r.read<String>('name')).toSet();
      expect(
        names,
        containsAll({'idx_pending_status_created', 'idx_pending_source_ref'}),
      );
      await db.close();
    },
  );

  // The following template shows how to write tests ensuring your migrations
  // preserve existing data.
  // Testing this can be useful for migrations that change existing columns
  // (e.g. by alterating their type or constraints). Migrations that only add
  // tables or columns typically don't need these advanced tests. For more
  // information, see https://drift.simonbinder.eu/migrations/tests/#verifying-data-integrity
  // TODO: This generated template shows how these tests could be written. Adopt
  // it to your own needs when testing migrations with data integrity.
  test('migration from v1 to v2 does not corrupt data', () async {
    // Add data to insert into the old database, and the expected rows after the
    // migration.
    // TODO: Fill these lists
    final oldUserSettingsData = <v1.UserSettingsData>[];
    final expectedNewUserSettingsData = <v2.UserSettingsData>[];

    final oldAccountsData = <v1.AccountsData>[];
    final expectedNewAccountsData = <v2.AccountsData>[];

    final oldCategoriesData = <v1.CategoriesData>[];
    final expectedNewCategoriesData = <v2.CategoriesData>[];

    final oldCounterpartiesData = <v1.CounterpartiesData>[];
    final expectedNewCounterpartiesData = <v2.CounterpartiesData>[];

    final oldIncomeSourcesData = <v1.IncomeSourcesData>[];
    final expectedNewIncomeSourcesData = <v2.IncomeSourcesData>[];

    final oldTagsData = <v1.TagsData>[];
    final expectedNewTagsData = <v2.TagsData>[];

    final oldTransactionsData = <v1.TransactionsData>[];
    final expectedNewTransactionsData = <v2.TransactionsData>[];

    final oldTransactionTagsData = <v1.TransactionTagsData>[];
    final expectedNewTransactionTagsData = <v2.TransactionTagsData>[];

    final oldExchangeRatesData = <v1.ExchangeRatesData>[];
    final expectedNewExchangeRatesData = <v2.ExchangeRatesData>[];

    final oldAppMetaData = <v1.AppMetaData>[];
    final expectedNewAppMetaData = <v2.AppMetaData>[];

    await verifier.testWithDataIntegrity(
      oldVersion: 1,
      newVersion: 2,
      createOld: v1.DatabaseAtV1.new,
      createNew: v2.DatabaseAtV2.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.userSettings, oldUserSettingsData);
        batch.insertAll(oldDb.accounts, oldAccountsData);
        batch.insertAll(oldDb.categories, oldCategoriesData);
        batch.insertAll(oldDb.counterparties, oldCounterpartiesData);
        batch.insertAll(oldDb.incomeSources, oldIncomeSourcesData);
        batch.insertAll(oldDb.tags, oldTagsData);
        batch.insertAll(oldDb.transactions, oldTransactionsData);
        batch.insertAll(oldDb.transactionTags, oldTransactionTagsData);
        batch.insertAll(oldDb.exchangeRates, oldExchangeRatesData);
        batch.insertAll(oldDb.appMeta, oldAppMetaData);
      },
      validateItems: (newDb) async {
        expect(
          expectedNewUserSettingsData,
          await newDb.select(newDb.userSettings).get(),
        );
        expect(
          expectedNewAccountsData,
          await newDb.select(newDb.accounts).get(),
        );
        expect(
          expectedNewCategoriesData,
          await newDb.select(newDb.categories).get(),
        );
        expect(
          expectedNewCounterpartiesData,
          await newDb.select(newDb.counterparties).get(),
        );
        expect(
          expectedNewIncomeSourcesData,
          await newDb.select(newDb.incomeSources).get(),
        );
        expect(expectedNewTagsData, await newDb.select(newDb.tags).get());
        expect(
          expectedNewTransactionsData,
          await newDb.select(newDb.transactions).get(),
        );
        expect(
          expectedNewTransactionTagsData,
          await newDb.select(newDb.transactionTags).get(),
        );
        expect(
          expectedNewExchangeRatesData,
          await newDb.select(newDb.exchangeRates).get(),
        );
        expect(expectedNewAppMetaData, await newDb.select(newDb.appMeta).get());
      },
    );
  });

  test(
    'v9 to v10 keeps rules, checks the notice time and pulls the rules again',
    () async {
      final schema = await verifier.schemaAt(9);
      schema.rawDatabase
        ..execute(
          'INSERT INTO accounts (id, created_at, updated_at, name, type, currency_code, '
          "opening_date) VALUES ('a1', 1, 1, 'Cash', 'cash', 'DOP', '2026-01-01')",
        )
        ..execute(
          'INSERT INTO recurring_rules (id, created_at, updated_at, name, kind, account_id, '
          'amount_minor, currency_code, frequency, "interval", start_on, mode) VALUES '
          "('r1', 1, 1, 'Rent', 'expense', 'a1', 500, 'DOP', 'monthly', 1, '2026-01-01', 'ask')",
        )
        ..execute(
          "INSERT INTO sync_cursors (table_name, cursor_us) VALUES ('recurring_rules', 9)",
        )
        ..execute(
          "INSERT INTO sync_cursors (table_name, cursor_us) VALUES ('accounts', 9)",
        );

      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 10);
      final rule = await db
          .customSelect('SELECT * FROM recurring_rules')
          .getSingle();
      expect(rule.read<String>('id'), 'r1');
      expect(rule.read<int?>('notice_minute'), isNull);
      final cursors = await db
          .customSelect('SELECT table_name FROM sync_cursors')
          .get();
      expect(cursors.map((c) => c.read<String>('table_name')), ['accounts']);
      await db.customStatement(
        'UPDATE recurring_rules SET notice_minute = 1439',
      );
      await expectLater(
        db.customStatement('UPDATE recurring_rules SET notice_minute = 1440'),
        throwsA(anything),
      );
      await db.close();
    },
  );

  test(
    'v10 to v11 keeps the settings and pulls them again for the look',
    () async {
      final schema = await verifier.schemaAt(10);
      schema.rawDatabase
        ..execute(
          'INSERT INTO user_settings (id, created_at, updated_at, base_currency, theme_mode) '
          "VALUES ('s1', 1, 1, 'DOP', 'dark')",
        )
        ..execute(
          "INSERT INTO sync_cursors (table_name, cursor_us) VALUES ('user_settings', 9)",
        )
        ..execute(
          "INSERT INTO sync_cursors (table_name, cursor_us) VALUES ('accounts', 9)",
        );

      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 11);
      final row = await db
          .customSelect('SELECT * FROM user_settings')
          .getSingle();
      expect(row.read<String>('id'), 's1');
      expect(row.read<String>('theme_mode'), 'dark');
      expect(row.read<String?>('appearance'), isNull);
      final cursors = await db
          .customSelect('SELECT table_name FROM sync_cursors')
          .get();
      expect(cursors.map((c) => c.read<String>('table_name')), ['accounts']);
      await db.close();
    },
  );
}
