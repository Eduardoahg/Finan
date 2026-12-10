import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../drift/default/generated/schema.dart';

const _insertAccount =
    'INSERT INTO accounts (id, created_at, updated_at, name, type, '
    "currency_code, opening_date) VALUES ('a1', 1, 1, 'Cash', 'cash', "
    "'DOP', '2026-01-01')";

String _insertTx(String id, {String? ruleId, String? dueOn, int? deletedAt}) =>
    'INSERT INTO transactions (id, created_at, updated_at, deleted_at, kind, '
    'occurred_at, occurred_on, account_id, amount_minor, currency_code, '
    'fx_rate_e8, base_amount_minor, recurring_rule_id'
    "${dueOn == null ? '' : ', recurring_due_on'}) VALUES ('$id', 1, 1, "
    "${deletedAt ?? 'NULL'}, 'expense', 1, '2026-01-02', 'a1', 500, 'DOP', "
    "100000000, 500, ${ruleId == null ? 'NULL' : "'$ruleId'"}"
    "${dueOn == null ? '' : ", '$dueOn'"})";

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  test('v1 -> v2 conserva transacciones existentes', () async {
    final schema = await verifier.schemaAt(1);
    schema.rawDatabase
      ..execute(_insertAccount)
      ..execute(_insertTx('t1'));

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 2);

    final row = await db
        .customSelect('SELECT id, amount_minor, recurring_due_on FROM transactions')
        .getSingle();
    expect(row.read<String>('id'), 't1');
    expect(row.read<int>('amount_minor'), 500);
    expect(row.data['recurring_due_on'], isNull);
    await db.close();
  });

  test('indice unico rechaza (rule, due_on) repetido aunque el primero este borrado', () async {
    final schema = await verifier.schemaAt(1);
    schema.rawDatabase.execute(_insertAccount);

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 2);

    await db.customStatement(_insertTx('t1', ruleId: 'r1', dueOn: '2026-02-01', deletedAt: 9));
    await expectLater(
      db.customStatement(_insertTx('t2', ruleId: 'r1', dueOn: '2026-02-01')),
      throwsA(isA<SqliteException>()),
    );
    await db.close();
  });
}
