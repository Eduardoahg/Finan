import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/id_generator.dart';
import '../domain/amortization.dart';
import '../domain/loan.dart';
import '../domain/loan_schedule_changes.dart';
import '../domain/loan_terms_extra.dart';

/// Days ahead of today that interest-only installments are kept generated.
/// Same value as `upcomingHorizonDays` (the projection window); not imported
/// from there because that provider file depends on the loan providers.
const interestOnlyHorizonDays = 90;

/// Writes and maps the extra terms of a loan: insurances, guarantees and rate
/// changes. Its writes must run inside the caller's DB transaction.
class LoanTermsWriter {
  const LoanTermsWriter(this._db, this._ids);

  final AppDatabase _db;
  final IdGenerator _ids;

  // ---------------------------------------------------- interest-only rows

  /// Interest-only installments from [firstDueOn] (seq [startSeq]) through
  /// today + [interestOnlyHorizonDays], at least one. [insurances] add their
  /// per-installment amount. Shared by loan creation and the later top-up of
  /// open-ended loans.
  static List<PlannedInstallment> interestOnlyUpToHorizon({
    required int remainingPrincipalMinor,
    required int rateBp,
    required LoanFrequency frequency,
    int? intervalDays,
    required String firstDueOn,
    required int startSeq,
    required DateTime today,
    List<LoanInsurance> insurances = const [],
  }) {
    final through = LocalDates.format(
      DateTime(today.year, today.month, today.day + interestOnlyHorizonDays),
    );
    final rows = Amortization.interestOnlyRows(
      remainingPrincipalMinor: remainingPrincipalMinor,
      rateBp: rateBp,
      frequency: frequency,
      intervalDays: intervalDays,
      firstDueOn: firstDueOn,
      startSeq: startSeq,
      throughOn: through,
    );
    return withInsurance(rows, insurances);
  }

  /// [rows] with the insurance due on each date.
  static List<PlannedInstallment> withInsurance(
    List<PlannedInstallment> rows,
    List<LoanInsurance> insurances,
  ) => [
    for (final r in rows)
      PlannedInstallment(
        seq: r.seq,
        dueOn: r.dueOn,
        principalMinor: r.principalMinor,
        interestMinor: r.interestMinor,
        insuranceMinor: LoanScheduleChanges.insuranceFor(r.dueOn, insurances),
      ),
  ];

  // ---------------------------------------------------------- validation

  /// Guarantee accounts must be live `savings` accounts, each used once.
  /// [accounts] are the live non-loan accounts.
  static Failure? checkGuarantees(
    List<LoanGuaranteeDraft> guarantees,
    Map<String, String> accountTypes,
  ) {
    final seen = <String>{};
    for (final g in guarantees) {
      final type = accountTypes[g.accountId];
      if (type == null) {
        return const ValidationFailure({'guarantees': 'La cuenta de la garantía no existe'});
      }
      if (type != 'savings') {
        return const ValidationFailure({'guarantees': 'La garantía debe ser una cuenta de ahorro'});
      }
      if (!seen.add(g.accountId)) {
        return const ValidationFailure({
          'guarantees': 'Una cuenta de ahorro solo puede garantizar una vez',
        });
      }
    }
    return null;
  }

  // -------------------------------------------------------------- inserts

  /// Inserts [drafts] as live insurances and returns them.
  Future<List<LoanInsurance>> insertInsurances(
    String loanId,
    List<LoanInsuranceDraft> drafts,
    int now,
  ) async {
    final out = <LoanInsurance>[];
    for (final d in drafts) {
      final label = d.label?.trim();
      final entity = LoanInsurance(
        id: _ids.next(),
        loanId: loanId,
        kind: d.kind,
        label: (label == null || label.isEmpty) ? null : label,
        amountMinor: d.amountMinor,
        effectiveOn: d.effectiveOn,
        endsOn: d.endsOn,
      );
      await _db
          .into(_db.loanInsurances)
          .insert(
            LoanInsurancesCompanion.insert(
              id: entity.id,
              createdAt: now,
              updatedAt: now,
              loanId: loanId,
              kind: entity.kind.name,
              label: Value(entity.label),
              amountMinor: entity.amountMinor,
              effectiveOn: entity.effectiveOn,
              endsOn: Value(entity.endsOn),
            ),
          );
      out.add(entity);
    }
    return out;
  }

  Future<void> insertGuarantees(String loanId, List<LoanGuaranteeDraft> drafts, int now) async {
    for (final d in drafts) {
      await _db
          .into(_db.loanGuarantees)
          .insert(
            LoanGuaranteesCompanion.insert(
              id: _ids.next(),
              createdAt: now,
              updatedAt: now,
              loanId: loanId,
              accountId: d.accountId,
              amountMinor: d.amountMinor,
            ),
          );
    }
  }

  // ------------------------------------------------------------- replaces

  Future<List<LoanInsurance>> replaceInsurances(
    String loanId,
    List<LoanInsuranceDraft> drafts,
    int now,
  ) async {
    await (_db.update(
      _db.loanInsurances,
    )..where((i) => i.loanId.equals(loanId) & i.deletedAt.isNull())).write(
      LoanInsurancesCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncState: const Value(1),
      ),
    );
    return insertInsurances(loanId, drafts, now);
  }

  Future<void> replaceGuarantees(String loanId, List<LoanGuaranteeDraft> drafts, int now) async {
    await (_db.update(
      _db.loanGuarantees,
    )..where((g) => g.loanId.equals(loanId) & g.deletedAt.isNull())).write(
      LoanGuaranteesCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncState: const Value(1),
      ),
    );
    await insertGuarantees(loanId, drafts, now);
  }

  /// Soft-deletes every live extra row of [loanId].
  Future<void> deleteAll(String loanId, int now) async {
    await (_db.update(
      _db.loanInsurances,
    )..where((i) => i.loanId.equals(loanId) & i.deletedAt.isNull())).write(
      LoanInsurancesCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncState: const Value(1),
      ),
    );
    await (_db.update(
      _db.loanGuarantees,
    )..where((g) => g.loanId.equals(loanId) & g.deletedAt.isNull())).write(
      LoanGuaranteesCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncState: const Value(1),
      ),
    );
    await (_db.update(
      _db.loanRateChanges,
    )..where((r) => r.loanId.equals(loanId) & r.deletedAt.isNull())).write(
      LoanRateChangesCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncState: const Value(1),
      ),
    );
  }

  // ---------------------------------------------------------- rate changes

  /// Live rate changes of [loanId], oldest first.
  Future<List<LoanRateChange>> rateChanges(String loanId) =>
      _rateChangesQuery(loanId).get().then((rows) => rows.map(_toRateChange).toList());

  Future<void> insertRateChange(String loanId, String effectiveOn, int rateBp, int now) => _db
      .into(_db.loanRateChanges)
      .insert(
        LoanRateChangesCompanion.insert(
          id: _ids.next(),
          createdAt: now,
          updatedAt: now,
          loanId: loanId,
          effectiveOn: effectiveOn,
          rateBp: rateBp,
        ),
      );

  Future<void> deleteRateChange(String id, int now) =>
      (_db.update(_db.loanRateChanges)..where((r) => r.id.equals(id))).write(
        LoanRateChangesCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
          syncState: const Value(1),
        ),
      );

  // ----------------------------------------------------- insurance changes

  Future<LoanInsuranceRow?> insuranceRow(String id) => (_db.select(
    _db.loanInsurances,
  )..where((i) => i.id.equals(id) & i.deletedAt.isNull())).getSingleOrNull();

  /// Ends the insurance [id] at [endsOn] (exclusive: not charged from then).
  Future<void> endInsurance(String id, String endsOn, int now) =>
      (_db.update(_db.loanInsurances)..where((i) => i.id.equals(id))).write(
        LoanInsurancesCompanion(
          endsOn: Value(endsOn),
          updatedAt: Value(now),
          syncState: const Value(1),
        ),
      );

  // ---------------------------------------------------------------- reads

  Future<List<LoanInsurance>> insurances(String loanId) =>
      _insurancesQuery(loanId).get().then((rows) => rows.map(_toInsurance).toList());

  Stream<List<LoanInsurance>> watchInsurances(String loanId) =>
      _insurancesQuery(loanId).watch().map((rows) => rows.map(_toInsurance).toList());

  Future<List<LoanGuarantee>> guarantees(String loanId) =>
      _guaranteesQuery(loanId).get().then((rows) => rows.map(_toGuarantee).toList());

  Stream<List<LoanGuarantee>> watchGuarantees(String loanId) =>
      _guaranteesQuery(loanId).watch().map((rows) => rows.map(_toGuarantee).toList());

  SimpleSelectStatement<$LoanGuaranteesTable, LoanGuaranteeRow> _guaranteesQuery(String loanId) =>
      _db.select(_db.loanGuarantees)
        ..where((g) => g.loanId.equals(loanId) & g.deletedAt.isNull())
        ..orderBy([(g) => OrderingTerm.asc(g.createdAt), (g) => OrderingTerm.asc(g.id)]);

  static LoanGuarantee _toGuarantee(LoanGuaranteeRow g) =>
      LoanGuarantee(id: g.id, loanId: g.loanId, accountId: g.accountId, amountMinor: g.amountMinor);

  Stream<List<LoanRateChange>> watchRateChanges(String loanId) =>
      _rateChangesQuery(loanId).watch().map((rows) => rows.map(_toRateChange).toList());

  SimpleSelectStatement<$LoanRateChangesTable, LoanRateChangeRow> _rateChangesQuery(
    String loanId,
  ) => _db.select(_db.loanRateChanges)
    ..where((r) => r.loanId.equals(loanId) & r.deletedAt.isNull())
    ..orderBy([(r) => OrderingTerm.asc(r.effectiveOn)]);

  static LoanRateChange _toRateChange(LoanRateChangeRow r) =>
      LoanRateChange(id: r.id, loanId: r.loanId, effectiveOn: r.effectiveOn, rateBp: r.rateBp);

  /// Σ live guarantees of `active` loans, by savings account id.
  Stream<Map<String, int>> watchCommittedByAccount() => _db
      .customSelect(
        'SELECT g.account_id AS account_id, SUM(g.amount_minor) AS total '
        'FROM loan_guarantees g JOIN loans l ON l.id = g.loan_id '
        "WHERE g.deleted_at IS NULL AND l.deleted_at IS NULL AND l.status = 'active' "
        'GROUP BY g.account_id',
        readsFrom: {_db.loanGuarantees, _db.loans},
      )
      .watch()
      .map((rows) => {for (final r in rows) r.read<String>('account_id'): r.read<int>('total')});

  SimpleSelectStatement<$LoanInsurancesTable, LoanInsuranceRow> _insurancesQuery(String loanId) =>
      _db.select(_db.loanInsurances)
        ..where((i) => i.loanId.equals(loanId) & i.deletedAt.isNull())
        ..orderBy([(i) => OrderingTerm.asc(i.effectiveOn), (i) => OrderingTerm.asc(i.createdAt)]);

  static LoanInsurance _toInsurance(LoanInsuranceRow r) => LoanInsurance(
    id: r.id,
    loanId: r.loanId,
    kind: InsuranceKind.values.byName(r.kind),
    label: r.label,
    amountMinor: r.amountMinor,
    effectiveOn: r.effectiveOn,
    endsOn: r.endsOn,
  );
}
