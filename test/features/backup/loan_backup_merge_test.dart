import 'dart:convert';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/features/backup/data/json_backup_service.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/loans/domain/payment_split.dart';
import 'package:flutter_test/flutter_test.dart';

import '../loans/data/loan_fixture.dart';

/// Loan rows, installments, payments and loan-linked transactions.
Future<List<String>> _loanDump(AppDatabase db) async => [
  ...await db.select(db.loans).get(),
  ...await db.select(db.loanInstallments).get(),
  ...await db.select(db.loanPayments).get(),
  ...await (db.select(db.transactions)..where((t) => t.loanId.isNotNull())).get(),
].map((r) => r.toString()).toList()..sort();

/// Every synced table plus the settings row.
Future<List<String>> _fullDump(AppDatabase db) async => [
  ...await db.select(db.userSettings).get(),
  ...await db.select(db.accounts).get(),
  ...await db.select(db.categories).get(),
  ...await db.select(db.counterparties).get(),
  ...await db.select(db.incomeSources).get(),
  ...await db.select(db.tags).get(),
  ...await db.select(db.exchangeRates).get(),
  ...await db.select(db.recurringRules).get(),
  ...await db.select(db.loans).get(),
  ...await db.select(db.loanInstallments).get(),
  ...await db.select(db.transactions).get(),
  ...await db.select(db.loanPayments).get(),
  ...await db.select(db.transactionTags).get(),
].map((r) => r.toString()).toList()..sort();

/// remaining principal == Σ open principal still owed, and per-part paid
/// (R25: Σ installment-kind payment parts) matches each row's paidMinor.
Future<void> _expectConsistent(LoanFixture f, String loanId) async {
  final loan = (await f.repo.watchLoan(loanId).first)!;
  final rows = [
    for (final i in await f.installments(loanId))
      if (i.deletedAt == null) i,
  ];
  final recorded = await f.repo.watchRecordedParts(loanId).first;
  final ids = {for (final i in rows) i.id};
  expect(recorded.keys.every(ids.contains), isTrue, reason: 'payments point at live rows');

  var open = 0;
  for (final i in rows) {
    final parts = recorded[i.id];
    if (parts != null) {
      expect(parts.principalMinor + parts.interestMinor + parts.feeMinor, i.paidMinor);
      expect(parts.principalMinor, lessThanOrEqualTo(i.principalMinor));
      expect(parts.interestMinor, lessThanOrEqualTo(i.interestMinor));
      expect(parts.feeMinor, lessThanOrEqualTo(i.feeMinor));
    }
    if (i.status == 'due' || i.status == 'partial') {
      open += i.principalMinor - (parts?.principalMinor ?? 0);
    }
  }
  expect(loan.remainingPrincipalMinor, open);

  final live = await (f.db.select(
    f.db.loanPayments,
  )..where((p) => p.loanId.equals(loanId) & p.deletedAt.isNull())).get();
  for (final p in live) {
    if (p.installmentId != null) expect(ids, contains(p.installmentId));
  }
}

void main() {
  late LoanFixture source;
  late LoanFixture target;
  late JsonBackupService sourceBackup;
  late JsonBackupService targetBackup;

  setUp(() {
    source = LoanFixture(DateTime(2026, 12, 10, 9));
    target = LoanFixture(DateTime(2026, 12, 11, 9));
    sourceBackup = JsonBackupService(source.db, const Clock());
    targetBackup = JsonBackupService(target.db, const Clock());
  });
  tearDown(() async {
    await source.close();
    await target.close();
  });

  void tick(LoanFixture f) => f.clock.current = f.clock.current.add(const Duration(minutes: 1));

  SplitParts full(LoanInstallmentRow i) => (
    feeMinor: i.feeMinor,
    insuranceMinor: 0,
    interestMinor: i.interestMinor,
    principalMinor: i.principalMinor,
  );

  /// A loan with a disbursement and its first installment paid.
  Future<(Loan, String)> seed(LoanFixture f) async {
    final pay = await f.newAccount('DOP');
    final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id, disbursement: true)));
    tick(f);
    final first = (await f.installments(loan.id)).first;
    ok(await f.repo.payInstallment(loan.id, parts: full(first), paidOn: '2026-12-05'));
    tick(f);
    return (loan, pay.id);
  }

  /// Undoes the payment, shortens the term (surplus installments are tombstoned) and
  /// pays the new first installment.
  Future<void> editTerms(LoanFixture f, String loanId, String payId) async {
    ok(await f.repo.deleteLastPayment(loanId));
    tick(f);
    final before = {for (final i in await f.installments(loanId)) i.id};
    ok(
      await f.repo.update(
        f.draft(paymentAccountId: payId, disbursement: true, termCount: 10).copyWith(id: loanId),
      ),
    );
    tick(f);
    final all = await f.installments(loanId);
    final after = [
      for (final i in all)
        if (i.deletedAt == null) i,
    ];
    expect(after, hasLength(10));
    expect(all.map((i) => i.id).toSet(), before, reason: 'same ids per seq');
    ok(await f.repo.payInstallment(loanId, parts: full(after.first), paidOn: '2026-12-07'));
    tick(f);
  }

  group('loan-level merge (R30)', () {
    test('local terms edit is newer: the old backup imports, local loan wins', () async {
      final (loan, payId) = await seed(source);
      final old = await sourceBackup.exportJson();
      ok(await targetBackup.import(old));

      await editTerms(target, loan.id, payId);
      final local = await _loanDump(target.db);

      ok(await targetBackup.import(old));
      expect(await _loanDump(target.db), local);
      expect(
        (await target.installments(loan.id)).where((i) => i.deletedAt == null),
        hasLength(10),
      );
      await _expectConsistent(target, loan.id);
    });

    test('backup is newer: its loan, installments and payments win', () async {
      final (loan, payId) = await seed(source);
      ok(await targetBackup.import(await sourceBackup.exportJson()));

      await editTerms(source, loan.id, payId);
      ok(await targetBackup.import(await sourceBackup.exportJson()));

      expect(await _loanDump(target.db), await _loanDump(source.db));
      expect(
        (await target.installments(loan.id)).where((i) => i.deletedAt == null),
        hasLength(10),
      );
      await _expectConsistent(target, loan.id);
      final payBalance = (await target.accounts.watchAccount(payId).first)!.balanceMinor;
      expect(payBalance, (await source.accounts.watchAccount(payId).first)!.balanceMinor);
      final hidden = (await target.repo.watchLoan(loan.id).first)!.accountId;
      expect(
        (await target.accounts.watchAccount(hidden).first)!.balanceMinor,
        (await source.accounts.watchAccount(hidden).first)!.balanceMinor,
      );
    });

    test('the summary counts the local loan rows the backup replaces (R32)', () async {
      final (loan, payId) = await seed(source);
      final first = await targetBackup.preview(await sourceBackup.exportJson());
      expect(ok(first).replacedLoans, isEmpty, reason: 'restore replaces nothing local');
      ok(await targetBackup.import(await sourceBackup.exportJson()));

      final livePayments = await (target.db.select(
        target.db.loanPayments,
      )..where((p) => p.loanId.equals(loan.id) & p.deletedAt.isNull())).get();
      final liveTxs = await (target.db.select(
        target.db.transactions,
      )..where((t) => t.loanId.equals(loan.id) & t.deletedAt.isNull())).get();
      expect(livePayments, isNotEmpty);
      expect(liveTxs, isNotEmpty);

      await editTerms(source, loan.id, payId);
      final newer = await sourceBackup.exportJson();
      final preview = ok(await targetBackup.preview(newer));
      expect(preview.replacedLoans, {
        loan.id: (payments: livePayments.length, transactions: liveTxs.length),
      });
      expect(preview.replacedLoanPayments, livePayments.length);
      expect(preview.replacedLoanTransactions, liveTxs.length);
      final applied = ok(await targetBackup.import(newer));
      expect(applied.replacedLoans, preview.replacedLoans);

      // Local newer: nothing local is replaced.
      tick(target);
      final next = (await target.installments(loan.id))[1];
      ok(await target.repo.payInstallment(loan.id, parts: full(next), paidOn: '2027-01-05'));
      expect(ok(await targetBackup.preview(newer)).replacedLoans, isEmpty);
    });

    test('a backup whose only change is a newer payment brings it in', () async {
      final (loan, _) = await seed(source);
      ok(await targetBackup.import(await sourceBackup.exportJson()));

      final second = (await source.installments(loan.id))[1];
      ok(await source.repo.payInstallment(loan.id, parts: full(second), paidOn: '2027-01-05'));
      ok(await targetBackup.import(await sourceBackup.exportJson()));

      expect(await _loanDump(target.db), await _loanDump(source.db));
      await _expectConsistent(target, loan.id);
    });

    test('a loan only in the backup merges in next to a local one', () async {
      final (theirs, _) = await seed(source);
      final (mine, _) = await seed(target);

      ok(await targetBackup.import(await sourceBackup.exportJson()));

      expect(await target.db.select(target.db.loans).get(), hasLength(2));
      await _expectConsistent(target, theirs.id);
      await _expectConsistent(target, mine.id);
    });
  });

  group('transactions.loan_id references (R31)', () {
    test('a transaction naming no loan rejects the whole import', () async {
      await seed(source);
      await seed(target);
      final backup = jsonDecode(await sourceBackup.exportJson()) as Map<String, dynamic>;
      final txs = (backup['tables'] as Map<String, dynamic>)['transactions'] as List<dynamic>;
      (txs.first as Map<String, dynamic>)['loanId'] = 'no-such-loan';
      final before = await _fullDump(target.db);

      final r = await targetBackup.import(jsonEncode(backup));

      expect(r, isA<Err<Object>>());
      expect((r as Err<Object>).failure, isA<ValidationFailure>());
      expect(await _fullDump(target.db), before);
    });
  });
}
