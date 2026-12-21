import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/utils/deterministic_ids.dart';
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

  group('v4', () {
    const insertLoan =
        'INSERT INTO loans (id, created_at, updated_at, name, direction, account_id, '
        'principal_minor, currency_code, interest_rate_bp, interest_method, start_on, '
        "term_count, frequency) VALUES ('l1', 1, 1, 'Prestamo', 'payable', 'a1', 1000, "
        "'DOP', 0, 'none', '2026-01-01', 2, 'monthly')";
    const insertSavings =
        'INSERT INTO accounts (id, created_at, updated_at, name, type, '
        "currency_code, opening_date) VALUES ('s1', 1, 1, 'Ahorro', 'savings', "
        "'DOP', '2026-01-01')";

    String loanTx(String id, String? loanId) =>
        'INSERT INTO transactions (id, created_at, updated_at, kind, occurred_at, '
        'occurred_on, account_id, amount_minor, currency_code, fx_rate_e8, '
        "base_amount_minor, loan_id) VALUES ('$id', 1, 1, 'expense', 1, '2026-01-02', "
        "'a1', 500, 'DOP', 100000000, 500, ${loanId == null ? 'NULL' : "'$loanId'"})";

    Future<AppDatabase> openV4() async {
      final schema = await verifier.schemaAt(3);
      schema.rawDatabase
        ..execute(_insertAccount)
        ..execute(insertSavings);
      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 4);
      return db;
    }

    test('v3 -> v4 conserva transacciones, prestamos, cuotas y pagos', () async {
      final schema = await verifier.schemaAt(3);
      schema.rawDatabase
        ..execute(_insertAccount)
        ..execute(insertLoan)
        ..execute(
          'INSERT INTO loan_installments (id, created_at, updated_at, loan_id, seq, '
          "due_on, principal_minor, interest_minor, status) VALUES ('i1', 1, 1, 'l1', "
          "1, '2026-02-01', 500, 0, 'due')",
        )
        ..execute(loanTx('t1', 'l1'))
        ..execute(loanTx('t2', null))
        ..execute(
          'INSERT INTO loan_payments (id, created_at, updated_at, loan_id, paid_on, '
          "principal_tx_id, kind, principal_minor) VALUES ('p1', 1, 1, 'l1', "
          "'2026-02-01', 't1', 'extra', 500)",
        );
      const tables = ['transactions', 'loans', 'loan_installments', 'loan_payments'];
      final before = <String, List<Map<String, Object?>>>{
        for (final t in tables)
          t: schema.rawDatabase.select('SELECT * FROM $t ORDER BY id').toList(),
      };

      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 4);

      for (final t in tables) {
        final rows = await db.customSelect('SELECT * FROM $t ORDER BY id').get();
        expect(rows.map((r) => r.data).toList(), before[t], reason: t);
        expect(rows, isNotEmpty, reason: t);
      }
      await db.close();
    });

    test('v3 -> v4 limpia loan_id huerfano', () async {
      final schema = await verifier.schemaAt(3);
      schema.rawDatabase
        ..execute(_insertAccount)
        ..execute(insertLoan)
        ..execute(loanTx('t1', 'l1'))
        ..execute(loanTx('t2', 'ghost'));

      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 4);

      final rows = await db.customSelect('SELECT id, loan_id FROM transactions ORDER BY id').get();
      expect(rows.map((r) => r.data['loan_id']).toList(), ['l1', null]);
      expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
      await db.close();
    });

    test('insertar transaccion con loan_id inexistente falla en v4', () async {
      final db = await openV4();
      await db.customStatement('PRAGMA foreign_keys = ON');
      await expectLater(db.customStatement(loanTx('t1', 'ghost')), throwsA(isA<SqliteException>()));
      await db.close();
    });

    test('indices de transactions presentes tras migrar', () async {
      final db = await openV4();
      final rows = await db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'index' AND tbl_name = 'transactions'",
          )
          .get();
      final names = rows.map((r) => r.read<String>('name')).toSet();
      expect(
        names,
        containsAll(<String>[
          'idx_tx_account_date',
          'idx_tx_to_account',
          'idx_tx_kind_date',
          'idx_tx_category',
          'idx_tx_sync',
          'idx_tx_loan',
          'idx_tx_recurring_occurrence',
        ]),
      );
      await db.close();
    });

    test('indice de aportes por transaccion presente tras migrar', () async {
      final db = await openV4();
      final rows = await db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'index' "
            "AND tbl_name = 'goal_contributions'",
          )
          .get();
      final names = rows.map((r) => r.read<String>('name')).toSet();
      expect(
        names,
        containsAll(<String>[
          'idx_goal_contributions_goal',
          'idx_goal_contribution_tx',
          'idx_goal_contributions_tx',
        ]),
      );
      await db.close();
    });

    String profile(String id, {int? deletedAt}) =>
        'INSERT INTO savings_profiles (id, created_at, updated_at, deleted_at, account_id, '
        "institution, kind, compounding) VALUES ('$id', 1, 1, ${deletedAt ?? 'NULL'}, 's1', "
        "'bank', 'demand', 'monthly')";

    test(
      'perfil duplicado vivo para una cuenta falla; con el anterior borrado, se permite',
      () async {
        final db = await openV4();
        await db.customStatement(profile('p1'));
        await expectLater(db.customStatement(profile('p2')), throwsA(isA<SqliteException>()));
        await db.customStatement("UPDATE savings_profiles SET deleted_at = 9 WHERE id = 'p1'");
        await db.customStatement(profile('p2'));
        await db.close();
      },
    );

    test('tasa repetida para la misma fecha viva falla', () async {
      final db = await openV4();
      String rate(String id) =>
          'INSERT INTO savings_rates (id, created_at, updated_at, account_id, rate_bp, '
          "effective_on) VALUES ('$id', 1, 1, 's1', 650, '2026-01-01')";
      await db.customStatement(rate('r1'));
      await expectLater(db.customStatement(rate('r2')), throwsA(isA<SqliteException>()));
      await db.close();
    });

    String goal() =>
        'INSERT INTO savings_goals (id, created_at, updated_at, name, target_minor, '
        "currency_code, account_id, start_on) VALUES ('g1', 1, 1, 'Viaje', 1000, 'DOP', "
        "'s1', '2026-01-01')";
    String contribution(String id, String kind, int amount, {String? txId}) =>
        'INSERT INTO goal_contributions (id, created_at, updated_at, goal_id, kind, '
        "transaction_id, amount_minor, occurred_on) VALUES ('$id', 1, 1, 'g1', '$kind', "
        "${txId == null ? 'NULL' : "'$txId'"}, $amount, '2026-01-05')";

    test('aporte deposit sin transaction_id falla', () async {
      final db = await openV4();
      await db.customStatement(goal());
      await expectLater(
        db.customStatement(contribution('c1', 'deposit', 100)),
        throwsA(isA<SqliteException>()),
      );
      await db.close();
    });

    test('assign con monto negativo falla', () async {
      final db = await openV4();
      await db.customStatement(goal());
      await expectLater(
        db.customStatement(contribution('c1', 'assign', -100)),
        throwsA(isA<SqliteException>()),
      );
      await db.customStatement(contribution('c2', 'assign', 100));
      await db.customStatement(contribution('c3', 'release', -100));
      await db.close();
    });

    test('aporte con la misma transaccion solo una vez entre los vivos', () async {
      final db = await openV4();
      await db.customStatement(goal());
      await db.customStatement(loanTx('t1', null));
      await db.customStatement(contribution('c1', 'deposit', 100, txId: 't1'));
      await expectLater(
        db.customStatement(contribution('c2', 'deposit', 50, txId: 't1')),
        throwsA(isA<SqliteException>()),
      );
      await db.close();
    });

    test('certificado exige todos sus campos y navideno exige interes simple', () async {
      final db = await openV4();
      await expectLater(
        db.customStatement(
          'INSERT INTO savings_profiles (id, created_at, updated_at, account_id, '
          "institution, kind, compounding) VALUES ('p1', 1, 1, 's1', 'bank', "
          "'certificate', 'atMaturity')",
        ),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        db.customStatement(
          'INSERT INTO savings_profiles (id, created_at, updated_at, account_id, '
          "institution, kind, compounding) VALUES ('p2', 1, 1, 's1', 'bank', "
          "'christmas', 'monthly')",
        ),
        throwsA(isA<SqliteException>()),
      );
      await db.customStatement(
        'INSERT INTO savings_profiles (id, created_at, updated_at, account_id, '
        'institution, kind, compounding, start_on, term_months, maturity_on, auto_renew, '
        "payout, early_penalty_bp) VALUES ('p3', 1, 1, 's1', 'bank', 'certificate', "
        "'atMaturity', '2026-01-01', 12, '2027-01-01', 0, 'reinvest', 2500)",
      );
      await db.close();
    });

    test('rate_bp fuera de 0..100000 falla', () async {
      final db = await openV4();
      String rate(String id, int bp, String on) =>
          'INSERT INTO savings_rates (id, created_at, updated_at, account_id, rate_bp, '
          "effective_on) VALUES ('$id', 1, 1, 's1', $bp, '$on')";
      await expectLater(
        db.customStatement(rate('r1', -1, '2026-01-01')),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        db.customStatement(rate('r2', 100001, '2026-01-02')),
        throwsA(isA<SqliteException>()),
      );
      await db.customStatement(rate('r3', 0, '2026-01-03'));
      await db.customStatement(rate('r4', 100000, '2026-01-04'));
      await db.close();
    });

    String demandProfile(String id, {int? withholdingBp, int? deletedAt = 9}) =>
        'INSERT INTO savings_profiles (id, created_at, updated_at, deleted_at, account_id, '
        "institution, kind, compounding${withholdingBp == null ? '' : ', withholding_bp'}) "
        "VALUES ('$id', 1, 1, ${deletedAt ?? 'NULL'}, 's1', 'bank', 'demand', 'monthly'"
        "${withholdingBp == null ? '' : ', $withholdingBp'})";

    test('withholding_bp fuera de 0..10000 falla', () async {
      final db = await openV4();
      await expectLater(
        db.customStatement(demandProfile('p1', withholdingBp: -1)),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        db.customStatement(demandProfile('p2', withholdingBp: 10001)),
        throwsA(isA<SqliteException>()),
      );
      await db.customStatement(demandProfile('p3', withholdingBp: 0));
      await db.customStatement(demandProfile('p4', withholdingBp: 10000));
      await db.close();
    });

    String certificate(String id, int termMonths) =>
        'INSERT INTO savings_profiles (id, created_at, updated_at, deleted_at, account_id, '
        'institution, kind, compounding, start_on, term_months, maturity_on, auto_renew, '
        "payout, early_penalty_bp) VALUES ('$id', 1, 1, 9, 's1', 'bank', 'certificate', "
        "'atMaturity', '2026-01-01', $termMonths, '2027-01-01', 0, 'reinvest', 2500)";

    test('term_months fuera de 1..600 falla', () async {
      final db = await openV4();
      await expectLater(db.customStatement(certificate('p1', 0)), throwsA(isA<SqliteException>()));
      await expectLater(
        db.customStatement(certificate('p2', 601)),
        throwsA(isA<SqliteException>()),
      );
      await db.customStatement(certificate('p3', 1));
      await db.customStatement(certificate('p4', 600));
      await db.close();
    });

    String goalWith(String id, {int target = 1000, String? deadline}) =>
        'INSERT INTO savings_goals (id, created_at, updated_at, name, target_minor, '
        "currency_code, account_id, start_on, deadline) VALUES ('$id', 1, 1, 'Viaje', "
        "$target, 'DOP', 's1', '2026-01-01', ${deadline == null ? 'NULL' : "'$deadline'"})";

    test('meta exige target_minor > 0 y deadline posterior a start_on', () async {
      final db = await openV4();
      await expectLater(
        db.customStatement(goalWith('g1', target: 0)),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        db.customStatement(goalWith('g2', deadline: '2026-01-01')),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        db.customStatement(goalWith('g3', deadline: '2025-12-31')),
        throwsA(isA<SqliteException>()),
      );
      await db.customStatement(goalWith('g4', target: 1, deadline: '2026-01-02'));
      await db.customStatement(goalWith('g5'));
      await db.close();
    });
  });

  group('v5', () {
    const insertLoan =
        'INSERT INTO loans (id, created_at, updated_at, name, direction, account_id, '
        'principal_minor, currency_code, interest_rate_bp, interest_method, start_on, '
        "term_count, frequency) VALUES ('l1', 1, 1, 'Prestamo', 'payable', 'a1', 1000, "
        "'DOP', 1200, 'french', '2026-01-01', 2, 'monthly')";
    const insertSavings =
        'INSERT INTO accounts (id, created_at, updated_at, name, type, '
        "currency_code, opening_date) VALUES ('s1', 1, 1, 'Ahorro', 'savings', "
        "'DOP', '2026-01-01')";

    Future<AppDatabase> openV5() async {
      final schema = await verifier.schemaAt(4);
      schema.rawDatabase
        ..execute(_insertAccount)
        ..execute(insertSavings)
        ..execute(insertLoan);
      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 5);
      await db.customStatement('PRAGMA foreign_keys = ON');
      return db;
    }

    test('v4 -> v5 keeps loans, installments and payments intact', () async {
      final schema = await verifier.schemaAt(4);
      schema.rawDatabase
        ..execute(_insertAccount)
        ..execute(insertLoan)
        // Interest-free loan with a term: valid in v4, must survive the rebuild.
        ..execute(
          insertLoan.replaceFirst("'l1'", "'l0'").replaceFirst("1200, 'french'", "0, 'none'"),
        )
        ..execute(
          'INSERT INTO loan_installments (id, created_at, updated_at, loan_id, seq, '
          "due_on, principal_minor, interest_minor, status) VALUES ('i1', 1, 1, 'l1', "
          "1, '2026-02-01', 500, 10, 'due'), ('i2', 1, 1, 'l1', 2, '2026-03-01', 500, 5, 'due')",
        )
        ..execute(
          'INSERT INTO transactions (id, created_at, updated_at, kind, occurred_at, '
          'occurred_on, account_id, amount_minor, currency_code, fx_rate_e8, '
          "base_amount_minor, loan_id) VALUES ('t1', 1, 1, 'expense', 1, '2026-01-02', "
          "'a1', 500, 'DOP', 100000000, 500, 'l1')",
        )
        ..execute(
          'INSERT INTO loan_payments (id, created_at, updated_at, loan_id, paid_on, '
          "principal_tx_id, kind, principal_minor) VALUES ('p1', 1, 1, 'l1', "
          "'2026-02-01', 't1', 'extra', 500)",
        );
      const tables = ['transactions', 'loans', 'loan_installments', 'loan_payments'];
      final before = <String, List<Map<String, Object?>>>{
        for (final t in tables)
          t: schema.rawDatabase.select('SELECT * FROM $t ORDER BY id').toList(),
      };

      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 5);

      for (final t in tables) {
        final rows = await db.customSelect('SELECT * FROM $t ORDER BY id').get();
        expect(rows, isNotEmpty, reason: t);
        // Every pre-existing column keeps its value; new columns are checked below.
        for (var i = 0; i < rows.length; i++) {
          for (final e in before[t]![i].entries) {
            expect(rows[i].data[e.key], e.value, reason: '$t.${e.key}');
          }
        }
      }
      final loan = (await db.customSelect("SELECT * FROM loans WHERE id = 'l1'").getSingle()).data;
      expect(loan['rate_entry'], 'annual');
      expect(loan['late_fee_kind'], 'none');
      expect(loan['collateral_kind'], 'none');
      expect(loan['closing_cost_minor'], 0);
      expect(loan['prepay_penalty_months'], isNull);
      final inst = await db.customSelect('SELECT insurance_minor FROM loan_installments').get();
      expect(inst.map((r) => r.read<int>('insurance_minor')), [0, 0]);
      final pay = await db
          .customSelect('SELECT insurance_minor, insurance_tx_id FROM loan_payments')
          .getSingle();
      expect(pay.read<int>('insurance_minor'), 0);
      expect(pay.data['insurance_tx_id'], isNull);

      expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
      final idx = await db
          .customSelect("SELECT name FROM sqlite_master WHERE type = 'index'")
          .get();
      expect(
        idx.map((r) => r.read<String>('name')),
        containsAll(<String>[
          'idx_loans_status',
          'idx_installment_seq',
          'idx_installment_due',
          'idx_loan_payments_loan',
          'idx_tx_loan',
          'idx_loan_rate_change_day',
          'idx_loan_insurances_loan',
          'idx_loan_guarantee_account',
          'idx_loan_guarantees_account',
        ]),
      );
      await db.close();
    });

    String loanWith(
      String id, {
      String cols = '',
      String vals = '',
      String method = 'french',
      int rate = 1200,
      String term = '12',
    }) =>
        'INSERT INTO loans (id, created_at, updated_at, name, direction, account_id, '
        'principal_minor, currency_code, interest_rate_bp, interest_method, start_on, '
        "term_count, frequency$cols) VALUES ('$id', 1, 1, 'P', 'payable', 'a1', 1000, "
        "'DOP', $rate, '$method', '2026-01-01', $term, 'monthly'$vals)";

    test('v5 loan CHECKs', () async {
      final db = await openV5();
      Future<void> rejects(String sql) =>
          expectLater(db.customStatement(sql), throwsA(isA<SqliteException>()));

      await rejects(loanWith('x1', rate: 1000001));
      await db.customStatement(loanWith('ok1', rate: 1000000));
      await rejects(loanWith('x2', method: 'interestOnly'));
      await rejects(loanWith('x3', method: 'interestOnly', rate: 0, term: 'NULL'));
      await db.customStatement(loanWith('ok2', method: 'interestOnly', term: 'NULL'));
      await rejects(loanWith('x4', cols: ', late_fee_kind', vals: ", 'percent'"));
      await rejects(loanWith('x5', cols: ', late_grace_days', vals: ', 61'));
      await rejects(loanWith('x6', cols: ', prepay_penalty_months', vals: ', 0'));
      await db.close();
    });

    test('v5 new tables CHECKs', () async {
      final db = await openV5();
      Future<void> rejects(String sql) =>
          expectLater(db.customStatement(sql), throwsA(isA<SqliteException>()));
      String insurance(String id, int amount, String from, String? to) =>
          'INSERT INTO loan_insurances (id, created_at, updated_at, loan_id, kind, '
          "amount_minor, effective_on, ends_on) VALUES ('$id', 1, 1, 'l1', 'life', $amount, "
          "'$from', ${to == null ? 'NULL' : "'$to'"})";
      String guarantee(String id, int amount, {int? deletedAt}) =>
          'INSERT INTO loan_guarantees (id, created_at, updated_at, deleted_at, loan_id, '
          "account_id, amount_minor) VALUES ('$id', 1, 1, ${deletedAt ?? 'NULL'}, 'l1', 's1', $amount)";
      String change(String id) =>
          'INSERT INTO loan_rate_changes (id, created_at, updated_at, loan_id, '
          "effective_on, rate_bp) VALUES ('$id', 1, 1, 'l1', '2026-06-01', 900)";

      await rejects(insurance('i1', 10, '2026-01-01', '2026-01-01'));
      await rejects(insurance('i2', 0, '2026-01-01', null));
      await db.customStatement(insurance('i3', 10, '2026-01-01', '2026-02-01'));

      await rejects(guarantee('g0', 0));
      await db.customStatement(guarantee('g1', 100));
      await rejects(guarantee('g2', 100));
      await db.customStatement("UPDATE loan_guarantees SET deleted_at = 9 WHERE id = 'g1'");
      await db.customStatement(guarantee('g3', 100));

      await db.customStatement(change('c1'));
      await rejects(change('c2'));
      await db.close();
    });
  });
  group('v6', () {
    const insertLoan =
        'INSERT INTO loans (id, created_at, updated_at, name, direction, account_id, '
        'principal_minor, currency_code, interest_rate_bp, interest_method, start_on, '
        "term_count, frequency) VALUES ('l1', 1, 1, 'Prestamo', 'payable', 'a1', 1000, "
        "'DOP', 1200, 'french', '2026-01-01', 2, 'monthly')";
    const insertSettings =
        'INSERT INTO user_settings (id, created_at, updated_at, base_currency) '
        "VALUES ('u1', 1, 1, 'DOP')";

    Future<AppDatabase> openV6() async {
      final schema = await verifier.schemaAt(5);
      schema.rawDatabase
        ..execute(_insertAccount)
        ..execute(insertSettings);
      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 6);
      await db.customStatement('PRAGMA foreign_keys = ON');
      return db;
    }

    test('v5 -> v6 keeps loans, installments, transactions and settings', () async {
      final schema = await verifier.schemaAt(5);
      schema.rawDatabase
        ..execute(_insertAccount)
        ..execute(insertSettings)
        ..execute(insertLoan)
        ..execute(
          'INSERT INTO loan_installments (id, created_at, updated_at, loan_id, seq, '
          "due_on, principal_minor, interest_minor, status) VALUES ('i1', 1, 1, 'l1', "
          "1, '2026-02-01', 500, 10, 'due'), ('i2', 1, 1, 'l1', 2, '2026-03-01', 500, 5, 'due')",
        )
        ..execute(
          'INSERT INTO transactions (id, created_at, updated_at, kind, occurred_at, '
          'occurred_on, account_id, amount_minor, currency_code, fx_rate_e8, '
          "base_amount_minor, loan_id) VALUES ('t1', 1, 1, 'expense', 1, '2026-01-02', "
          "'a1', 500, 'DOP', 100000000, 500, 'l1')",
        )
        ..execute(
          'INSERT INTO loan_payments (id, created_at, updated_at, loan_id, paid_on, '
          "principal_tx_id, kind, principal_minor) VALUES ('p1', 1, 1, 'l1', "
          "'2026-02-01', 't1', 'extra', 500)",
        );
      const tables = [
        'transactions',
        'loans',
        'loan_installments',
        'loan_payments',
        'user_settings',
      ];
      final before = <String, List<Map<String, Object?>>>{
        for (final t in tables)
          t: schema.rawDatabase.select('SELECT * FROM $t ORDER BY id').toList(),
      };

      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 6);

      for (final t in tables) {
        final rows = await db.customSelect('SELECT * FROM $t ORDER BY id').get();
        expect(rows.length, before[t]!.length, reason: t);
        for (var i = 0; i < rows.length; i++) {
          for (final e in before[t]![i].entries) {
            expect(rows[i].data[e.key], e.value, reason: '$t.${e.key}');
          }
        }
      }
      final loan = (await db.customSelect("SELECT * FROM loans WHERE id = 'l1'").getSingle()).data;
      expect(loan['card_account_id'], isNull);
      expect(loan['card_plan_kind'], isNull);
      expect(loan['disbursement_account_id'], isNull);
      final inst = await db.customSelect('SELECT auto_post_skipped FROM loan_installments').get();
      expect(inst.map((r) => r.read<int>('auto_post_skipped')), [0, 0]);
      final tx = (await db.customSelect('SELECT * FROM transactions').getSingle()).data;
      expect(tx['online_purchase_id'], isNull);
      expect(tx['purchase_role'], isNull);
      final settings = (await db.customSelect('SELECT * FROM user_settings').getSingle()).data;
      expect(settings['customs_threshold_minor'], 20000);
      expect(settings['customs_itbis_bp'], 1800);
      expect(settings['customs_duty_bp'], 2000);

      expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
      final idx = await db
          .customSelect("SELECT name FROM sqlite_master WHERE type = 'index'")
          .get();
      expect(
        idx.map((r) => r.read<String>('name')),
        containsAll(<String>[
          'idx_loans_status',
          'idx_installment_seq',
          'idx_installment_due',
          'idx_loan_payments_loan',
          'idx_tx_loan',
          'idx_tx_account_date',
          'idx_tx_to_account',
          'idx_tx_kind_date',
          'idx_tx_category',
          'idx_tx_sync',
          'idx_tx_recurring_occurrence',
          'idx_tx_purchase_role',
          'idx_card_statement_note',
        ]),
      );
      await db.close();
    });

    String loanWith(String id, {String cols = '', String vals = '', String dir = 'payable'}) =>
        'INSERT INTO loans (id, created_at, updated_at, name, direction, account_id, '
        'principal_minor, currency_code, interest_rate_bp, interest_method, start_on, '
        "term_count, frequency$cols) VALUES ('$id', 1, 1, 'P', '$dir', 'a1', 1000, "
        "'DOP', 1200, 'french', '2026-01-01', 12, 'monthly'$vals)";

    String purchase(
      String id, {
      int product = 100,
      int courier = 20,
      int taxes = 5,
      int total = 125,
    }) =>
        'INSERT INTO online_purchases (id, created_at, updated_at, name, ordered_on, '
        'base_currency, price_usd_minor, shipping_usd_minor, weight_tenths_lb, duty_bp, '
        'itbis_bp, threshold_usd_minor, fx_rate_e8, est_product_minor, est_courier_minor, '
        "est_taxes_minor, est_total_minor) VALUES ('$id', 1, 1, 'Zapatos', '2026-01-01', "
        "'DOP', 100, 0, 10, 2000, 1800, 20000, 6000000000, $product, $courier, $taxes, $total)";

    String purchaseTx(String id, {String? purchaseId, String? role, int? deletedAt}) =>
        'INSERT INTO transactions (id, created_at, updated_at, deleted_at, kind, '
        'occurred_at, occurred_on, account_id, amount_minor, currency_code, fx_rate_e8, '
        'base_amount_minor, online_purchase_id, purchase_role) VALUES '
        "('$id', 1, 1, ${deletedAt ?? 'NULL'}, 'expense', 1, '2026-01-02', 'a1', 500, "
        "'DOP', 100000000, 500, ${purchaseId == null ? 'NULL' : "'$purchaseId'"}, "
        "${role == null ? 'NULL' : "'$role'"})";

    test('v6 CHECKs', () async {
      final db = await openV6();
      Future<void> rejects(String sql) =>
          expectLater(db.customStatement(sql), throwsA(isA<SqliteException>()));

      // Card plan columns come together and only on payable loans.
      await rejects(loanWith('x1', cols: ', card_plan_kind', vals: ", 'extraFinancing'"));
      await rejects(loanWith('x2', cols: ', card_account_id', vals: ", 'a1'"));
      await rejects(
        loanWith(
          'x3',
          dir: 'receivable',
          cols: ', card_account_id, card_plan_kind',
          vals: ", 'a1', 'installmentPurchase'",
        ),
      );
      await rejects(
        loanWith('x4', cols: ', card_account_id, card_plan_kind', vals: ", 'a1', 'bogus'"),
      );
      await db.customStatement(
        loanWith(
          'ok1',
          cols: ', card_account_id, card_plan_kind',
          vals: ", 'a1', 'extraFinancing'",
        ),
      );

      // Purchase links on transactions.
      await rejects(purchaseTx('t0', role: 'courier'));
      await rejects(purchaseTx('t0', purchaseId: 'op1'));
      await db.customStatement(purchase('op1'));
      await rejects(purchaseTx('t0', purchaseId: 'op1', role: 'bogus'));
      await db.customStatement(purchaseTx('t1', purchaseId: 'op1', role: 'courier'));
      await rejects(purchaseTx('t2', purchaseId: 'op1', role: 'courier'));
      await db.customStatement(purchaseTx('t3', purchaseId: 'op1', role: 'product'));
      await db.customStatement("UPDATE transactions SET deleted_at = 9 WHERE id = 't1'");
      await db.customStatement(purchaseTx('t4', purchaseId: 'op1', role: 'courier'));

      // Online purchases.
      await rejects(purchase('op2', total: 126));
      await rejects(purchase('op3', taxes: -5, total: 115));

      // Statement notes: one live note per account and statement date.
      String note(String id, {int? deletedAt}) =>
          'INSERT INTO card_statement_notes (id, created_at, updated_at, deleted_at, '
          "account_id, statement_on, min_payment_minor) VALUES ('$id', 1, 1, "
          "${deletedAt ?? 'NULL'}, 'a1', '2026-01-15', 100)";
      await db.customStatement(note('n1'));
      await rejects(note('n2'));
      await db.customStatement("UPDATE card_statement_notes SET deleted_at = 9 WHERE id = 'n1'");
      await db.customStatement(note('n3'));

      // User settings.
      await rejects("UPDATE user_settings SET customs_itbis_bp = 10001 WHERE id = 'u1'");
      await rejects("UPDATE user_settings SET customs_duty_bp = -1 WHERE id = 'u1'");
      await rejects("UPDATE user_settings SET customs_threshold_minor = -1 WHERE id = 'u1'");

      // Couriers.
      await rejects(
        'INSERT INTO couriers (id, created_at, updated_at, name, currency_code, '
        "per_lb_minor, fixed_fee_minor) VALUES ('c0', 1, 1, 'Aeropost', 'USD', -1, 0)",
      );
      await db.customStatement(
        'INSERT INTO couriers (id, created_at, updated_at, name, currency_code, '
        "per_lb_minor, fixed_fee_minor) VALUES ('c1', 1, 1, 'Aeropost', 'USD', 300, 100)",
      );
      await db.close();
    });
  });

  group('v7', () {
    const insertLoan =
        'INSERT INTO loans (id, created_at, updated_at, name, direction, account_id, '
        'principal_minor, currency_code, interest_rate_bp, interest_method, start_on, '
        "term_count, frequency) VALUES ('l1', 1, 1, 'Prestamo', 'payable', 'a1', 1000, "
        "'DOP', 1200, 'french', '2026-01-01', 3, 'monthly')";

    String installment(String id, int seq, {int? deletedAt, int syncState = 0}) =>
        'INSERT INTO loan_installments (id, created_at, updated_at, deleted_at, '
        'sync_state, loan_id, seq, due_on, principal_minor, interest_minor, status) '
        "VALUES ('$id', 1, 1, ${deletedAt ?? 'NULL'}, $syncState, 'l1', $seq, "
        "'2026-0$seq-01', 300, 10, 'due')";

    test('v6 -> v7 re-keys installments and loan payments, creates sync_cursors', () async {
      final schema = await verifier.schemaAt(6);
      schema.rawDatabase
        ..execute(_insertAccount)
        ..execute(insertLoan)
        ..execute(installment('0190-a', 1))
        ..execute(installment('0190-b', 2))
        ..execute(installment('0190-c', 3))
        ..execute(
          'INSERT INTO loan_payments (id, created_at, updated_at, loan_id, '
          "installment_id, paid_on, kind) VALUES ('p1', 1, 1, 'l1', '0190-b', "
          "'2026-02-01', 'installment')",
        );
      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 7);

      final rows = await db
          .customSelect('SELECT id, seq, sync_state FROM loan_installments ORDER BY seq')
          .get();
      expect(rows.map((r) => r.read<String>('id')), [
        for (var seq = 1; seq <= 3; seq++) DeterministicIds.installment('l1', seq),
      ]);
      expect(rows.map((r) => r.read<int>('sync_state')), [1, 1, 1]);

      final payment = await db.customSelect('SELECT installment_id FROM loan_payments').getSingle();
      expect(payment.read<String>('installment_id'), DeterministicIds.installment('l1', 2));
      expect(
        (await db.customSelect('SELECT sync_state FROM loan_payments').getSingle()).read<int>(
          'sync_state',
        ),
        1,
      );

      final cursors = await db.customSelect('SELECT * FROM sync_cursors').get();
      expect(cursors, isEmpty);
      // Keyset cursor: (microseconds, id), id empty at the start.
      await db.customStatement("INSERT INTO sync_cursors (table_name, cursor_us) VALUES ('t', 5)");
      final cursor = await db
          .customSelect('SELECT cursor_us, cursor_id FROM sync_cursors')
          .getSingle();
      expect(cursor.read<int>('cursor_us'), 5);
      expect(cursor.read<String>('cursor_id'), '');
      await db.close();
    });

    test('v6 -> v7 cut off between the two updates leaves no payment without its row', () async {
      final schema = await verifier.schemaAt(6);
      schema.rawDatabase
        ..execute(_insertAccount)
        ..execute(insertLoan)
        ..execute(installment('0190-a', 1))
        ..execute(
          'INSERT INTO loan_payments (id, created_at, updated_at, loan_id, '
          "installment_id, paid_on, kind) VALUES ('p1', 1, 1, 'l1', '0190-a', "
          "'2026-02-01', 'installment')",
        )
        ..execute(
          'CREATE TRIGGER cut BEFORE UPDATE ON loan_payments '
          "BEGIN SELECT RAISE(ABORT, 'cut off'); END",
        );
      final cut = AppDatabase(schema.newConnection());
      await expectLater(cut.customSelect('SELECT 1').get(), throwsA(anything));
      await cut.close();
      schema.rawDatabase.execute('DROP TRIGGER cut');

      final db = AppDatabase(schema.newConnection());
      final payment = await db.customSelect('SELECT installment_id FROM loan_payments').getSingle();
      expect(payment.read<String>('installment_id'), DeterministicIds.installment('l1', 1));
      expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
      await db.close();
    });

    test('v6 -> v7 gives deleted installments sharing a seq a retired id', () async {
      final schema = await verifier.schemaAt(6);
      // The shipped v6 index forbids this state, so build it by hand to cover
      // the defensive path of the migration.
      schema.rawDatabase
        ..execute(_insertAccount)
        ..execute(insertLoan)
        ..execute('DROP INDEX idx_installment_seq')
        ..execute(installment('old-dead1', 1, deletedAt: 5))
        ..execute(installment('old-live', 1))
        ..execute(installment('old-dead2', 1, deletedAt: 6))
        ..execute(installment('old-two', 2, deletedAt: 7));
      final db = AppDatabase(schema.newConnection());

      final rows = await db
          .customSelect('SELECT id, seq, deleted_at FROM loan_installments ORDER BY created_at, id')
          .get();
      final ids = {for (final r in rows) r.read<int?>('deleted_at') ?? 0: r.read<String>('id')};
      expect(ids[0], DeterministicIds.installment('l1', 1));
      expect(ids[5], DeterministicIds.retiredInstallment('old-dead1'));
      expect(ids[6], DeterministicIds.retiredInstallment('old-dead2'));
      // A deleted row without a live twin gets the plain deterministic id.
      expect(ids[7], DeterministicIds.installment('l1', 2));
      expect(rows.map((r) => r.read<String>('id')).toSet(), hasLength(4));
      await db.close();
    });
  });
  group('v8', () {
    test('migration from v7 to v8 keeps transactions and creates empty inbox tables', () async {
      final schema = await verifier.schemaAt(7);
      schema.rawDatabase
        ..execute(_insertAccount)
        ..execute(_insertTx('t1'));

      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 8);

      final tx = await db.customSelect('SELECT id, amount_minor FROM transactions').getSingle();
      expect(tx.read<String>('id'), 't1');
      expect(tx.read<int>('amount_minor'), 500);
      expect(await db.customSelect('SELECT * FROM pending_items').get(), isEmpty);
      expect(await db.customSelect('SELECT * FROM processed_messages').get(), isEmpty);
      await db.close();
    });

    test('only one pending item per source_ref_hash', () async {
      final db = AppDatabase(NativeDatabase.memory());
      String insert(String id, String status) =>
          'INSERT INTO pending_items (id, source, payload_json, confidence_bp, '
          "dedupe_hash, source_ref_hash, status, created_at) VALUES ('$id', 'paste', "
          "'{}', 5000, 'd', 'ref', '$status', 1)";
      await db.customStatement(insert('p1', 'approved'));
      await db.customStatement(insert('p2', 'pending'));
      await expectLater(db.customStatement(insert('p3', 'pending')), throwsA(anything));
      await db.close();
    });
  });
}
