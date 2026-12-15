import 'dart:convert';

import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/backup/data/json_backup_service.dart';
import 'package:finan_app/features/backup/domain/backup_models.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/loans/domain/loan_terms_extra.dart';
import 'package:flutter_test/flutter_test.dart';

import '../loans/data/loan_fixture.dart';

/// A row as text without its edit time and settings id: a restore re-stamps
/// rows and keeps the local settings id (sync).
String _row(Object r) => r
    .toString()
    .replaceAll(RegExp(r'updatedAt: \d+'), 'updatedAt: _')
    .replaceAll(RegExp(r'UserSettingsRow\(id: [^,]+'), 'UserSettingsRow(id: _');

/// Rate changes, insurances and guarantees (tombstones included), as text.
Future<List<String>> _rdDump(AppDatabase db, {bool liveOnly = false}) async {
  final rows = [
    ...await db.select(db.loanRateChanges).get(),
    ...await db.select(db.loanInsurances).get(),
    ...await db.select(db.loanGuarantees).get(),
  ];
  return [
    for (final r in rows)
      if (!liveOnly || (r as dynamic).deletedAt == null) _row(r),
  ]..sort();
}

void main() {
  late LoanFixture source;
  late LoanFixture target;
  late JsonBackupService sourceBackup;
  late JsonBackupService targetBackup;

  setUp(() {
    source = LoanFixture(DateTime(2026, 12, 10, 9));
    target = LoanFixture(DateTime(2026, 12, 9, 9));
    sourceBackup = JsonBackupService(source.db, const Clock());
    targetBackup = JsonBackupService(target.db, FakeClock(DateTime.utc(2026, 12)));
  });
  tearDown(() async {
    await source.close();
    await target.close();
  });

  void tick(LoanFixture f) => f.clock.current = f.clock.current.add(const Duration(minutes: 1));

  Future<Account> savings(LoanFixture f) async => ok(
    await f.accounts.save(
      Account(
        id: '',
        name: 'Ahorro',
        type: AccountType.savings,
        currencyCode: 'DOP',
        openingBalanceMinor: 1000000,
        openingDate: DateTime(2026, 1),
      ),
    ),
  );

  const life = LoanInsuranceDraft(
    kind: InsuranceKind.life,
    label: 'Vida',
    amountMinor: 150000,
    effectiveOn: '2026-12-01',
  );

  /// French loan with a life insurance and a pledged savings account.
  Future<(Loan, LoanDraft)> seedBase(LoanFixture f) async {
    final pay = await f.newAccount('DOP');
    final sav = await savings(f);
    final draft = f
        .draft(paymentAccountId: pay.id)
        .copyWith(
          insurances: [life],
          guarantees: [LoanGuaranteeDraft(accountId: sav.id, amountMinor: 500000)],
        );
    tick(f);
    return (ok(await f.repo.create(draft)), draft);
  }

  /// [seedBase] + a closed second insurance, 2 rate changes and a payment.
  Future<Loan> seedFull(LoanFixture f) async {
    final (loan, _) = await seedBase(f);
    ok(
      await f.repo.addInsurance(
        loan.id,
        const LoanInsuranceDraft(
          kind: InsuranceKind.fire,
          label: 'Incendio',
          amountMinor: 40000,
          effectiveOn: '2027-03-01',
        ),
      ),
    );
    tick(f);
    final fire = (await f.repo.watchInsurances(loan.id).first).firstWhere(
      (i) => i.kind == InsuranceKind.fire,
    );
    ok(await f.repo.endInsurance(fire.id, endsOn: '2027-06-01'));
    tick(f);
    ok(await f.repo.changeRate(loan.id, effectiveOn: '2027-02-15', rateBp: 1800));
    tick(f);
    ok(await f.repo.changeRate(loan.id, effectiveOn: '2027-05-15', rateBp: 2400));
    tick(f);
    final first = (await f.installments(loan.id)).first;
    ok(
      await f.repo.payInstallment(
        loan.id,
        parts: (
          feeMinor: 0,
          insuranceMinor: first.insuranceMinor,
          interestMinor: first.interestMinor,
          principalMinor: first.principalMinor,
        ),
        paidOn: '2026-12-05',
      ),
    );
    tick(f);
    return loan;
  }

  test('backup schema version is 6 and the file carries the three tables', () async {
    expect(kBackupSchemaVersion, 6);
    await seedBase(source);
    final json = jsonDecode(await sourceBackup.exportJson()) as Map<String, dynamic>;
    expect(json['schemaVersion'], 6);
    final tables = json['tables'] as Map<String, dynamic>;
    expect(tables['loanInsurances'], hasLength(1));
    expect(tables['loanGuarantees'], hasLength(1));
    expect(tables.containsKey('loanRateChanges'), isTrue);
  });

  test('2 rate changes, 2 insurances (one closed) and a guarantee round-trip', () async {
    final loan = await seedFull(source);
    expect(await source.db.select(source.db.loanRateChanges).get(), hasLength(2));
    expect(await source.db.select(source.db.loanInsurances).get(), hasLength(2));

    final imported = await targetBackup.import(await sourceBackup.exportJson());
    expect(
      imported.isOk,
      isTrue,
      reason: imported is Err<ImportSummary>
          ? (imported.failure as ValidationFailure).fieldErrors.toString()
          : '',
    );

    expect(await _rdDump(target.db), await _rdDump(source.db));
    expect(await _rdDump(target.db), hasLength(5));
    final rows = await target.installments(loan.id);
    expect(rows.first.status, 'paid', reason: 'a paid installment with insurance imports');
    expect(
      [for (final r in rows) _row(r)],
      [for (final r in await source.installments(loan.id)) _row(r)],
    );
  });

  test('backup wins: local rate changes, insurances and guarantees are tombstoned', () async {
    final (loan, draft) = await seedBase(source);
    ok(await targetBackup.import(await sourceBackup.exportJson()));
    final localBefore = await _rdDump(target.db, liveOnly: true);
    expect(localBefore, hasLength(2));

    // Local-only rows on the target.
    tick(target);
    ok(await target.repo.changeRate(loan.id, effectiveOn: '2027-01-15', rateBp: 900));
    ok(
      await target.repo.addInsurance(
        loan.id,
        const LoanInsuranceDraft(
          kind: InsuranceKind.vehicle,
          amountMinor: 10000,
          effectiveOn: '2027-01-01',
        ),
      ),
    );
    final imported = {for (final r in await source.db.select(source.db.loanInsurances).get()) r.id};
    final localOnly = {
      for (final r in await target.db.select(target.db.loanRateChanges).get()) r.id,
      for (final r in await target.db.select(target.db.loanInsurances).get())
        if (!imported.contains(r.id)) r.id,
    };

    // The source changes later: a newer loan row, a rate change and insurances.
    // The rename comes first: with live rate changes a terms rewrite is refused.
    ok(await source.repo.update(draft.copyWith(id: loan.id, name: 'Moto nueva')));
    tick(source);
    ok(await source.repo.changeRate(loan.id, effectiveOn: '2027-02-15', rateBp: 1800));
    tick(source);
    ok(
      await source.repo.addInsurance(
        loan.id,
        const LoanInsuranceDraft(
          kind: InsuranceKind.fire,
          amountMinor: 40000,
          effectiveOn: '2027-03-01',
        ),
      ),
    );
    tick(source);
    ok(
      await source.repo.addInsurance(
        loan.id,
        const LoanInsuranceDraft(
          kind: InsuranceKind.other,
          amountMinor: 5000,
          effectiveOn: '2027-04-01',
        ),
      ),
    );

    ok(await targetBackup.import(await sourceBackup.exportJson()));

    expect(await _rdDump(target.db, liveOnly: true), await _rdDump(source.db, liveOnly: true));
    final tombstoned = [
      for (final r in await target.db.select(target.db.loanRateChanges).get())
        if (localOnly.contains(r.id)) r.deletedAt,
      for (final r in await target.db.select(target.db.loanInsurances).get())
        if (localOnly.contains(r.id)) r.deletedAt,
    ];
    expect(tombstoned, hasLength(2));
    expect(tombstoned.every((d) => d != null), isTrue);
  });

  test('a v4 backup (without the tables or the v5 columns) imports with defaults', () async {
    final pay = await source.newAccount('DOP');
    final loan = ok(await source.repo.create(source.draft(paymentAccountId: pay.id)));
    final json = jsonDecode(await sourceBackup.exportJson()) as Map<String, dynamic>;
    json['schemaVersion'] = 4;
    final tables = json['tables'] as Map<String, dynamic>
      ..remove('loanRateChanges')
      ..remove('loanInsurances')
      ..remove('loanGuarantees');
    const v5Columns = {
      'loans': [
        'rateEntry',
        'closingCostMinor',
        'lateFeeKind',
        'lateFeeBp',
        'lateFeeMinor',
        'lateGraceDays',
        'prepayPenaltyBp',
        'prepayPenaltyMonths',
        'collateralKind',
        'collateralNote',
      ],
      'loanInstallments': ['insuranceMinor'],
      'loanPayments': ['insuranceMinor', 'insuranceTxId'],
    };
    v5Columns.forEach((table, columns) {
      for (final row in tables[table] as List<dynamic>) {
        columns.forEach((row as Map<String, dynamic>).remove);
      }
    });

    final r = await targetBackup.import(jsonEncode(json));

    expect(r.isOk, isTrue);
    expect(await _rdDump(target.db), isEmpty);
    final imported = (await target.db.select(target.db.loans).get()).single;
    expect(imported.id, loan.id);
    expect(imported.lateFeeKind, 'none');
    expect(imported.closingCostMinor, 0);
    expect(await target.installments(loan.id), hasLength(12));
  });

  test('after importing, the interest-only dues are generated', () async {
    final pay = await source.newAccount('DOP');
    final loan = ok(
      await source.repo.create(
        source.draft(
          paymentAccountId: pay.id,
          method: InterestMethod.interestOnly,
          termCount: null,
          startOn: '2026-01-01',
          rateBp: 24000,
          principal: 1000000,
        ),
      ),
    );
    final backedUp = (await source.installments(loan.id)).length;
    ok(await targetBackup.import(await sourceBackup.exportJson()));

    // The backup page calls this right after a successful import; here the
    // repository is called directly (the page flow is a thin wrapper).
    final created = await target.repo.ensureInterestOnlyInstallments(today: '2027-06-10');

    expect(created, greaterThan(0));
    expect((await target.installments(loan.id)).length, backedUp + created);
  });
}
