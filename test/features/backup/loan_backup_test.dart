import 'dart:convert';

import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/features/backup/data/json_backup_service.dart';
import 'package:finan_app/features/backup/domain/backup_models.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:flutter_test/flutter_test.dart';

import '../loans/data/loan_fixture.dart';

/// A row as text without its edit time and settings id: a restore re-stamps
/// rows and keeps the local settings id (sync).
String _row(Object r) => r
    .toString()
    .replaceAll(RegExp(r'updatedAt: \d+'), 'updatedAt: _')
    .replaceAll(RegExp(r'UserSettingsRow\(id: [^,]+'), 'UserSettingsRow(id: _');

Future<String> _seed(LoanFixture f) async {
  final pay = await f.newAccount('DOP');
  final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id, disbursement: true)));
  final inst = (await f.installments(loan.id)).first;
  // Partial installment payment: exercises the per-part columns (R14).
  ok(
    await f.repo.payInstallment(
      loan.id,
      parts: (
        feeMinor: 0,
        insuranceMinor: 0,
        interestMinor: inst.interestMinor,
        principalMinor: 100,
      ),
      paidOn: '2026-12-05',
    ),
  );
  ok(
    await f.repo.payExtra(
      loan.id,
      principalMinor: 5000,
      mode: ExtraPaymentMode.reduceTerm,
      paidOn: '2026-12-06',
    ),
  );
  return loan.id;
}

void main() {
  late LoanFixture source;
  late JsonBackupService backup;
  setUp(() {
    source = LoanFixture(DateTime(2026, 12, 10, 9));
    backup = JsonBackupService(source.db, const Clock());
  });
  tearDown(() => source.close());

  AppDatabase newDb() {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    return db;
  }

  test('roundtrip keeps loan, installments, payments, tx loanId and hidden account', () async {
    final loanId = await _seed(source);
    final json = await backup.exportJson();

    final target = newDb();
    ok(await JsonBackupService(target, const Clock()).import(json));

    Future<List<Object>> dump(AppDatabase db) async => [
      ...await db.select(db.loans).get(),
      ...await db.select(db.loanInstallments).get(),
      ...await db.select(db.loanPayments).get(),
    ];
    final a = (await dump(source.db)).map(_row).toList()..sort();
    final b = (await dump(target)).map(_row).toList()..sort();
    expect(b, a);
    expect(await target.select(target.loanPayments).get(), hasLength(2));
    expect(
      (await target.select(target.loanInstallments).get()).any((i) => i.paidMinor > 0),
      isTrue,
    );

    final srcTx = {for (final t in await source.allTransactions()) t.id: t.loanId};
    final dstTx = {for (final t in await target.select(target.transactions).get()) t.id: t.loanId};
    expect(dstTx, srcTx);
    expect(dstTx.values.where((v) => v == loanId), isNotEmpty);

    final loan = await target.select(target.loans).getSingle();
    final hidden = await (target.select(
      target.accounts,
    )..where((x) => x.id.equals(loan.accountId))).getSingle();
    expect(hidden.type, (await source.accountRow(loan.accountId)).type);
  });

  test('remainingPrincipalMinor and per-part paid survive the roundtrip', () async {
    final loanId = await _seed(source);
    final json = await backup.exportJson();

    final target = LoanFixture(DateTime(2026, 12, 10, 9));
    addTearDown(target.close);
    ok(await JsonBackupService(target.db, const Clock()).import(json));

    final before = (await source.repo.watchLoan(loanId).first)!;
    final after = (await target.repo.watchLoan(loanId).first)!;
    expect(after.remainingPrincipalMinor, before.remainingPrincipalMinor);
    expect(
      await target.repo.watchRecordedParts(loanId).first,
      await source.repo.watchRecordedParts(loanId).first,
    );
  });

  test('previous-version backup without loan tables imports', () async {
    await _seed(source);
    final decoded = jsonDecode(await backup.exportJson()) as Map<String, dynamic>;
    decoded['schemaVersion'] = kBackupSchemaVersion - 1;
    final tables = decoded['tables'] as Map<String, dynamic>
      ..remove('loans')
      ..remove('loanInstallments')
      ..remove('loanPayments');
    for (final t in tables['transactions'] as List<dynamic>) {
      (t as Map<String, dynamic>).remove('loanId');
    }

    final target = newDb();
    ok(await JsonBackupService(target, const Clock()).import(jsonEncode(decoded)));
    expect(await target.select(target.loans).get(), isEmpty);
    expect(await target.select(target.transactions).get(), isNotEmpty);
  });

  test('rejects newer backup version', () async {
    await _seed(source);
    final decoded = jsonDecode(await backup.exportJson()) as Map<String, dynamic>;
    decoded['schemaVersion'] = kBackupSchemaVersion + 1;
    final target = newDb();
    expect(
      await JsonBackupService(target, const Clock()).import(jsonEncode(decoded)),
      isA<Err<ImportSummary>>(),
    );
  });

  test('rejects malformed loan rows without writing anything', () async {
    await _seed(source);
    final json = await backup.exportJson();

    Future<void> expectRejected(
      String table,
      void Function(Map<String, dynamic> row) mutate,
    ) async {
      final decoded = jsonDecode(json) as Map<String, dynamic>;
      final rows = (decoded['tables'] as Map<String, dynamic>)[table] as List<dynamic>;
      mutate(rows.first as Map<String, dynamic>);
      final target = newDb();
      final result = await JsonBackupService(target, const Clock()).import(jsonEncode(decoded));
      expect(result, isA<Err<ImportSummary>>(), reason: '$table mutation');
      expect(await target.select(target.accounts).get(), isEmpty);
      expect(await target.select(target.transactions).get(), isEmpty);
      expect(await target.select(target.loans).get(), isEmpty);
      expect(await target.select(target.loanInstallments).get(), isEmpty);
      expect(await target.select(target.loanPayments).get(), isEmpty);
    }

    await expectRejected('loans', (r) => r['interestMethod'] = 'bogus');
    await expectRejected('loans', (r) => r['status'] = 'bogus');
    await expectRejected('loans', (r) => r['frequency'] = 'bogus');
    await expectRejected('loans', (r) => r['direction'] = 'bogus');
    await expectRejected('loans', (r) => r['startOn'] = '2026-2-5');
    await expectRejected('loans', (r) => r['firstDueOn'] = 'not-a-date');
    await expectRejected('loanInstallments', (r) => r['dueOn'] = '2026-13-45');
    await expectRejected('loanInstallments', (r) => r['status'] = 'bogus');
    await expectRejected('loanPayments', (r) => r['paidOn'] = 'x');
    await expectRejected('loanPayments', (r) => r['kind'] = 'bogus');
  });
  group('rejects inconsistent loan data without writing anything', () {
    Future<void> expectRejected(
      String table,
      void Function(Map<String, dynamic> row, Map<String, dynamic> tables) mutate,
    ) async {
      await _seed(source);
      final decoded = jsonDecode(await backup.exportJson()) as Map<String, dynamic>;
      final tables = decoded['tables'] as Map<String, dynamic>;
      mutate((tables[table] as List<dynamic>).first as Map<String, dynamic>, tables);
      final target = newDb();
      final result = await JsonBackupService(target, const Clock()).import(jsonEncode(decoded));
      expect(result, isA<Err<ImportSummary>>());
      expect(await target.select(target.accounts).get(), isEmpty);
      expect(await target.select(target.transactions).get(), isEmpty);
      expect(await target.select(target.loans).get(), isEmpty);
      expect(await target.select(target.loanInstallments).get(), isEmpty);
      expect(await target.select(target.loanPayments).get(), isEmpty);
    }

    test('paid above the installment total', () async {
      await expectRejected('loanInstallments', (r, _) {
        r['paidMinor'] =
            (r['principalMinor'] as int) + (r['interestMinor'] as int) + (r['feeMinor'] as int) + 1;
        r['status'] = 'skipped';
      });
    });

    test('status inconsistent with paid', () async {
      // First installment is partially paid in the seed: partial is valid.
      await expectRejected('loanInstallments', (r, _) {
        expect(r['status'], 'partial');
        r['status'] = 'due';
      });
      await expectRejected('loanInstallments', (r, _) {
        r['status'] = 'paid';
        r['paidMinor'] =
            (r['principalMinor'] as int) + (r['interestMinor'] as int) + (r['feeMinor'] as int) + 1;
      });
      await expectRejected('loanInstallments', (r, _) {
        r['paidMinor'] = 0;
      });
      await expectRejected('loanInstallments', (r, _) {
        r['paidMinor'] =
            (r['principalMinor'] as int) + (r['interestMinor'] as int) + (r['feeMinor'] as int);
      });
    });

    test('loan account of the wrong type or currency', () async {
      await expectRejected('loans', (r, tables) {
        final acc = (tables['accounts'] as List<dynamic>).cast<Map<String, dynamic>>().firstWhere(
          (a) => a['id'] == r['accountId'],
        );
        acc['type'] = 'checking';
      });
      await expectRejected('loans', (r, tables) {
        final acc = (tables['accounts'] as List<dynamic>).cast<Map<String, dynamic>>().firstWhere(
          (a) => a['id'] == r['accountId'],
        );
        acc['type'] = 'loanReceivable';
      });
      await expectRejected('loans', (r, tables) {
        final acc = (tables['accounts'] as List<dynamic>).cast<Map<String, dynamic>>().firstWhere(
          (a) => a['id'] == r['accountId'],
        );
        acc['currencyCode'] = 'USD';
      });
      await expectRejected('loans', (r, tables) {
        r['accountId'] = 'missing-account';
      });
    });
  });
  group('roundtrip of states built through the repository', () {
    Future<void> expectRoundtrip() async {
      final json = await backup.exportJson();
      final target = newDb();
      ok(await JsonBackupService(target, const Clock()).import(json));
      Future<List<String>> dump(AppDatabase db) async => [
        ...await db.select(db.loans).get(),
        ...await db.select(db.loanInstallments).get(),
        ...await db.select(db.loanPayments).get(),
      ].map(_row).toList()..sort();
      final a = await dump(source.db);
      expect(a, isNotEmpty);
      expect(await dump(target), a);
    }

    test('partial installment closed by an extra that pays off the loan', () async {
      final pay = await source.newAccount('DOP');
      final loan = ok(await source.repo.create(source.draft(paymentAccountId: pay.id)));
      final inst = (await source.installments(loan.id)).first;
      ok(
        await source.repo.payInstallment(
          loan.id,
          parts: (
            feeMinor: 0,
            insuranceMinor: 0,
            interestMinor: inst.interestMinor,
            principalMinor: 100,
          ),
          paidOn: '2026-12-05',
        ),
      );
      final left = (await source.repo.watchLoan(loan.id).first)!.remainingPrincipalMinor;
      ok(
        await source.repo.payExtra(
          loan.id,
          principalMinor: left,
          mode: ExtraPaymentMode.reduceTerm,
          paidOn: '2026-12-06',
        ),
      );
      final rows = await source.installments(loan.id);
      expect(
        rows.any((r) => r.status == 'paid' && r.paidMinor < r.principalMinor + r.interestMinor),
        isTrue,
      );
      await expectRoundtrip();
    });

    test('extra reduceTerm then deleteLastPayment', () async {
      final pay = await source.newAccount('DOP');
      final loan = ok(await source.repo.create(source.draft(paymentAccountId: pay.id)));
      final inst = (await source.installments(loan.id)).first;
      ok(
        await source.repo.payInstallment(
          loan.id,
          parts: (
            feeMinor: 0,
            insuranceMinor: 0,
            interestMinor: inst.interestMinor,
            principalMinor: inst.principalMinor,
          ),
          paidOn: '2026-12-05',
        ),
      );
      ok(
        await source.repo.payExtra(
          loan.id,
          principalMinor: 20000,
          mode: ExtraPaymentMode.reduceTerm,
          paidOn: '2026-12-06',
        ),
      );
      expect((await source.installments(loan.id)).any((r) => r.status == 'skipped'), isTrue);
      ok(await source.repo.deleteLastPayment(loan.id));
      await expectRoundtrip();
    });

    test('written-off receivable', () async {
      final pay = await source.newAccount('DOP');
      final loan = ok(
        await source.repo.create(
          source.draft(paymentAccountId: pay.id, direction: LoanDirection.receivable),
        ),
      );
      ok(await source.repo.writeOff(loan.id));
      await expectRoundtrip();
    });
  });
}
