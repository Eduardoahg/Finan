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

  test('v2 -> v3 conserva reglas y transacciones', () async {
    final schema = await verifier.schemaAt(2);
    schema.rawDatabase
      ..execute(_insertAccount)
      ..execute(
        'INSERT INTO recurring_rules (id, created_at, updated_at, name, kind, '
        'account_id, amount_minor, currency_code, frequency, "interval", '
        "start_on, mode) VALUES ('r1', 1, 1, 'Renta', 'expense', 'a1', 500, "
        "'DOP', 'monthly', 1, '2026-01-01', 'ask')",
      )
      ..execute(_insertTx('t1', ruleId: 'r1', dueOn: '2026-02-01'));

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 3);

    final rule = await db
        .customSelect('SELECT id, name, amount_minor FROM recurring_rules')
        .getSingle();
    expect(rule.read<String>('name'), 'Renta');
    expect(rule.read<int>('amount_minor'), 500);
    final tx = await db
        .customSelect('SELECT id, recurring_rule_id, recurring_due_on, loan_id FROM transactions')
        .getSingle();
    expect(tx.read<String>('recurring_rule_id'), 'r1');
    expect(tx.read<String>('recurring_due_on'), '2026-02-01');
    expect(tx.data['loan_id'], isNull);
    await db.close();
  });

  test('cuota con seq repetido en el mismo prestamo falla', () async {
    final schema = await verifier.schemaAt(2);
    schema.rawDatabase.execute(_insertAccount);

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 3);

    await db.customStatement(
      'INSERT INTO loans (id, created_at, updated_at, name, direction, account_id, '
      'principal_minor, currency_code, interest_rate_bp, interest_method, start_on, '
      "term_count, frequency) VALUES ('l1', 1, 1, 'Prestamo', 'payable', 'a1', 1000, "
      "'DOP', 0, 'none', '2026-01-01', 2, 'monthly')",
    );
    String inst(String id, int seq) =>
        'INSERT INTO loan_installments (id, created_at, updated_at, loan_id, seq, '
        "due_on, principal_minor, interest_minor, status) VALUES ('$id', 1, 1, 'l1', "
        "$seq, '2026-02-01', 500, 0, 'due')";
    await db.customStatement(inst('i1', 1));
    await expectLater(db.customStatement(inst('i2', 1)), throwsA(isA<SqliteException>()));
    await db.customStatement(inst('i3', 2));
    await db.close();
  });
  test('pago de prestamo: montos por defecto 0 y no negativos', () async {
    final schema = await verifier.schemaAt(2);
    schema.rawDatabase.execute(_insertAccount);

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 3);

    await db.customStatement(
      'INSERT INTO loans (id, created_at, updated_at, name, direction, account_id, '
      'principal_minor, currency_code, interest_rate_bp, interest_method, start_on, '
      "frequency) VALUES ('l1', 1, 1, 'Prestamo', 'payable', 'a1', 1000, "
      "'DOP', 0, 'none', '2026-01-01', 'monthly')",
    );
    await db.customStatement(
      'INSERT INTO loan_payments (id, created_at, updated_at, loan_id, paid_on, kind) '
      "VALUES ('p1', 1, 1, 'l1', '2026-02-01', 'extra')",
    );
    final row = await db
        .customSelect('SELECT principal_minor, interest_minor, fee_minor FROM loan_payments')
        .getSingle();
    expect(row.read<int>('principal_minor'), 0);
    expect(row.read<int>('interest_minor'), 0);
    expect(row.read<int>('fee_minor'), 0);
    for (final column in ['principal_minor', 'interest_minor', 'fee_minor']) {
      await expectLater(
        db.customStatement('UPDATE loan_payments SET $column = -1'),
        throwsA(isA<SqliteException>()),
      );
    }
    await db.close();
  });
}
