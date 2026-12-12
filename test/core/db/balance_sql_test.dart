import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/balance_sql.dart';
import 'package:flutter_test/flutter_test.dart';

String _account(String id, int opening) =>
    'INSERT INTO accounts (id, created_at, updated_at, name, type, currency_code, '
    "opening_balance_minor, opening_date) VALUES ('$id', 1, 1, '$id', 'cash', 'DOP', "
    "$opening, '2026-01-01')";

String _tx(String id, String kind, int amount, {String? to, int? toAmount, int? deletedAt}) =>
    'INSERT INTO transactions (id, created_at, updated_at, deleted_at, kind, occurred_at, '
    'occurred_on, account_id, amount_minor, currency_code, fx_rate_e8, base_amount_minor, '
    "to_account_id, to_amount_minor, to_currency_code) VALUES ('$id', 1, 1, ${deletedAt ?? 'NULL'}, '$kind', 1, "
    "'2026-01-02', 'a1', $amount, 'DOP', 100000000, $amount, "
    "${to == null ? 'NULL' : "'$to'"}, ${toAmount ?? 'NULL'}, ${to == null ? 'NULL' : "'DOP'"})";

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test(
    'accountBalanceSql: opening + income - expense - transfers out + in + adjustments',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      await db.customStatement(_account('a1', 1000));
      await db.customStatement(_account('a2', 0));
      await db.customStatement(_tx('t1', 'income', 500));
      await db.customStatement(_tx('t2', 'expense', 200));
      await db.customStatement(_tx('t3', 'transfer', 100, to: 'a2', toAmount: 90));
      await db.customStatement(_tx('t4', 'adjustment', -30));
      await db.customStatement(_tx('t5', 'income', 999, deletedAt: 5));
      final rows = await db
          .customSelect('SELECT a.id, $accountBalanceSql AS balance FROM accounts a ORDER BY a.id')
          .get();
      expect(
        {for (final r in rows) r.read<String>('id'): r.read<int>('balance')},
        {'a1': 1000 + 500 - 200 - 100 - 30, 'a2': 90},
      );
      await db.close();
    },
  );
}
