import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/repository_guard.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/id_generator.dart';
import '../../counterparties/domain/counterparty.dart';
import '../../transactions/data/drift_transaction_repository.dart';
import '../../transactions/domain/transaction_entry.dart';
import '../../transactions/domain/transaction_validator.dart';
import '../domain/amortization.dart';
import '../domain/loan.dart';
import '../domain/loan_repository.dart';
import '../domain/loan_validator.dart';

const _termsLocked = ValidationFailure({
  'terms': 'Con pagos registrados solo puedes cambiar nombre, contraparte, cuenta de pago y notas',
});

const _missingRate = ValidationFailure({'fxRate': 'Falta la tasa de cambio'});

/// Thrown inside a DB transaction to roll it back; never leaves this file.
class _Rollback implements Exception {
  const _Rollback(this.failure);
  final Failure failure;
}

class DriftLoanRepository implements LoanRepository {
  DriftLoanRepository(this._db, this._clock, this._ids, this._txs, this._counterparties);

  final AppDatabase _db;
  final Clock _clock;
  final IdGenerator _ids;
  final DriftTransactionRepository _txs;
  final CounterpartyRepository _counterparties;

  /// Loan row + counterparty name + hidden-account balance (computed like
  /// the account balance query). Values are bound as parameters.
  static const String _loanSelect = '''
SELECT l.*, c.name AS counterparty_name,
  a.opening_balance_minor
  + COALESCE((
      SELECT SUM(CASE t.kind
        WHEN 'income' THEN t.amount_minor
        WHEN 'expense' THEN -t.amount_minor
        WHEN 'transfer' THEN -t.amount_minor
        ELSE t.amount_minor END)
      FROM transactions t
      WHERE t.account_id = a.id AND t.deleted_at IS NULL), 0)
  + COALESCE((
      SELECT SUM(t.to_amount_minor)
      FROM transactions t
      WHERE t.to_account_id = a.id AND t.kind = 'transfer'
        AND t.deleted_at IS NULL), 0)
  AS balance_minor
FROM loans l
JOIN accounts a ON a.id = l.account_id
LEFT JOIN counterparties c ON c.id = l.counterparty_id
''';

  Set<TableInfo<Table, dynamic>> get _loanReads => {
    _db.loans,
    _db.accounts,
    _db.transactions,
    _db.counterparties,
  };

  // ---------------------------------------------------------------- reads

  @override
  Stream<List<Loan>> watchLoans() => _db
      .customSelect(
        '${_loanSelect}WHERE l.deleted_at IS NULL ORDER BY l.start_on DESC, l.name COLLATE NOCASE',
        readsFrom: _loanReads,
      )
      .watch()
      .map((rows) => [for (final r in rows) _mapLoan(r)]);

  @override
  Stream<Loan?> watchLoan(String id) => _db
      .customSelect(
        '${_loanSelect}WHERE l.id = ?1 AND l.deleted_at IS NULL',
        variables: [Variable.withString(id)],
        readsFrom: _loanReads,
      )
      .watchSingleOrNull()
      .map((r) => r == null ? null : _mapLoan(r));

  Future<Loan?> _loadLoan(String id) async {
    final row = await _db
        .customSelect(
          '${_loanSelect}WHERE l.id = ?1 AND l.deleted_at IS NULL',
          variables: [Variable.withString(id)],
          readsFrom: _loanReads,
        )
        .getSingleOrNull();
    return row == null ? null : _mapLoan(row);
  }

  Loan _mapLoan(QueryRow q) {
    final r = _db.loans.map(q.data);
    final direction = LoanDirection.values.byName(r.direction);
    final balance = q.read<int>('balance_minor');
    return Loan(
      id: r.id,
      name: r.name,
      direction: direction,
      counterpartyId: r.counterpartyId,
      counterpartyName: q.readNullable<String>('counterparty_name'),
      accountId: r.accountId,
      paymentAccountId: r.paymentAccountId,
      principalMinor: r.principalMinor,
      currencyCode: r.currencyCode,
      interestRateBp: r.interestRateBp,
      interestMethod: InterestMethod.values.byName(r.interestMethod),
      startOn: r.startOn,
      termCount: r.termCount,
      frequency: LoanFrequency.values.byName(r.frequency),
      intervalDays: r.intervalDays,
      firstDueOn: r.firstDueOn,
      status: LoanStatus.values.byName(r.status),
      notes: r.notes,
      remainingPrincipalMinor: direction == LoanDirection.payable ? -balance : balance,
    );
  }

  @override
  Stream<List<LoanInstallment>> watchInstallments(String loanId) {
    final i = _db.loanInstallments;
    return (_db.select(i)
          ..where((x) => x.loanId.equals(loanId) & x.deletedAt.isNull())
          ..orderBy([(x) => OrderingTerm.asc(x.seq)]))
        .watch()
        .map((rows) => [for (final r in rows) _mapInstallment(r)]);
  }

  LoanInstallment _mapInstallment(LoanInstallmentRow r) => LoanInstallment(
    id: r.id,
    loanId: r.loanId,
    seq: r.seq,
    dueOn: r.dueOn,
    principalMinor: r.principalMinor,
    interestMinor: r.interestMinor,
    feeMinor: r.feeMinor,
    paidMinor: r.paidMinor,
    status: InstallmentStatus.values.byName(r.status),
  );

  @override
  Stream<List<LoanPayment>> watchPayments(String loanId) {
    final p = _db.loanPayments;
    return (_db.select(p)
          ..where((x) => x.loanId.equals(loanId) & x.deletedAt.isNull())
          ..orderBy([(x) => OrderingTerm.asc(x.paidOn), (x) => OrderingTerm.asc(x.createdAt)]))
        .watch()
        .map(
          (rows) => [
            for (final r in rows)
              LoanPayment(
                id: r.id,
                loanId: r.loanId,
                installmentId: r.installmentId,
                paidOn: r.paidOn,
                principalTxId: r.principalTxId,
                interestTxId: r.interestTxId,
                feeTxId: r.feeTxId,
                kind: LoanPaymentKind.values.byName(r.kind),
                principalMinor: r.principalMinor,
                interestMinor: r.interestMinor,
                feeMinor: r.feeMinor,
              ),
          ],
        );
  }

  @override
  Stream<List<(Loan, LoanInstallment)>> watchOpenInstallments() {
    final i = _db.loanInstallments;
    final l = _db.loans;
    final query = _db.select(i).join([innerJoin(l, l.id.equalsExp(i.loanId))])
      ..where(
        i.deletedAt.isNull() &
            l.deletedAt.isNull() &
            l.status.equals('active') &
            i.status.isIn(const ['due', 'partial']),
      )
      ..orderBy([OrderingTerm.asc(i.dueOn), OrderingTerm.asc(i.seq)]);
    return query.watch().asyncMap((rows) async {
      final loans = <String, Loan?>{};
      final out = <(Loan, LoanInstallment)>[];
      for (final row in rows) {
        final inst = _mapInstallment(row.readTable(i));
        final loan = loans[inst.loanId] ??= await _loadLoan(inst.loanId);
        if (loan != null) out.add((loan, inst));
      }
      return out;
    });
  }

  // --------------------------------------------------------------- writes

  @override
  Future<Result<Loan>> create(LoanDraft input) => guardStorage('loan.create', () async {
    try {
      return await _db.transaction<Result<Loan>>(() async {
        final prepared = await _prepare(input);
        if (prepared is Err<_Prepared>) return Err(prepared.failure);
        final p = (prepared as Ok<_Prepared>).value;

        final now = _clock.nowUtcMs();
        final accountId = _ids.next();
        final loanId = _ids.next();

        final disbursement = await _disbursementDraft(p, accountId, loanId, null);
        if (disbursement is Err<TransactionDraft?>) return Err(disbursement.failure);
        final disbursementDraft = (disbursement as Ok<TransactionDraft?>).value;

        await _db
            .into(_db.accounts)
            .insert(_accountCompanion(p, accountId, disbursementDraft == null, now, now));
        final counterpartyId = await _counterpartyId(p.draft.counterpartyName);
        await _db
            .into(_db.loans)
            .insert(
              _loanCompanion(
                p.draft,
                accountId,
                counterpartyId,
              ).copyWith(id: Value(loanId), createdAt: Value(now), updatedAt: Value(now)),
            );
        await _insertInstallments(loanId, p, now);

        if (disbursementDraft != null) await _writeTx(disbursementDraft);
        final loan = await _loadLoan(loanId);
        if (loan == null) throw const _Rollback(NotFoundFailure());
        return Ok(loan);
      });
    } on _Rollback catch (e) {
      return Err(e.failure);
    }
  });

  @override
  Future<Result<Loan>> update(LoanDraft input) => guardStorage('loan.update', () async {
    final id = input.id;
    if (id == null) return const Err(NotFoundFailure());
    try {
      return await _db.transaction<Result<Loan>>(() async {
        final existing = await (_db.select(
          _db.loans,
        )..where((l) => l.id.equals(id) & l.deletedAt.isNull())).getSingleOrNull();
        if (existing == null) return const Err(NotFoundFailure());

        // Installments paid at creation (no payment rows) stay paid, whatever
        // the edit form sends.
        final prepared = await _prepare(
          input.copyWith(alreadyPaidCount: await _creationPaidCount(id)),
        );
        if (prepared is Err<_Prepared>) return Err(prepared.failure);
        final p = (prepared as Ok<_Prepared>).value;
        final d = p.draft;

        final termsChanged = _termsChanged(existing, d);
        if (termsChanged && await _hasTermPayments(id)) return const Err(_termsLocked);

        final now = _clock.nowUtcMs();
        final accountId = existing.accountId;

        if (!termsChanged) {
          final counterpartyId = await _counterpartyId(d.counterpartyName);
          await (_db.update(_db.loans)..where((l) => l.id.equals(id))).write(
            LoansCompanion(
              name: Value(d.name),
              counterpartyId: Value(counterpartyId),
              paymentAccountId: Value(d.paymentAccountId),
              notes: Value(d.notes),
              updatedAt: Value(now),
              syncState: const Value(1),
            ),
          );
          await (_db.update(_db.accounts)..where((a) => a.id.equals(accountId))).write(
            AccountsCompanion(
              name: Value(d.name),
              updatedAt: Value(now),
              syncState: const Value(1),
            ),
          );
        } else {
          final existingTx = await _loanTransactionId(id);
          final disbursement = await _disbursementDraft(p, accountId, id, existingTx);
          if (disbursement is Err<TransactionDraft?>) return Err(disbursement.failure);
          final disbursementDraft = (disbursement as Ok<TransactionDraft?>).value;
          // Nothing is written before this point: the counterparty and the
          // rate/validation checks all come first.
          final counterpartyId = await _counterpartyId(d.counterpartyName);

          await (_db.update(_db.accounts)..where((a) => a.id.equals(accountId))).write(
            _accountCompanion(p, accountId, disbursementDraft == null, now, null),
          );
          await (_db.update(_db.loans)..where((l) => l.id.equals(id))).write(
            _loanCompanion(
              d,
              accountId,
              counterpartyId,
            ).copyWith(updatedAt: Value(now), syncState: const Value(1)),
          );
          // Nothing references the old rows (no payments), and the unique
          // (loan_id, seq) index would reject soft-deleted duplicates.
          await (_db.delete(_db.loanInstallments)..where((i) => i.loanId.equals(id))).go();
          await _insertInstallments(id, p, now);

          if (disbursementDraft != null) {
            await _writeTx(disbursementDraft);
          } else if (existingTx != null) {
            await (_db.update(_db.transactions)..where((t) => t.id.equals(existingTx))).write(
              TransactionsCompanion(
                deletedAt: Value(now),
                updatedAt: Value(now),
                syncState: const Value(1),
              ),
            );
          }
        }
        final loan = await _loadLoan(id);
        if (loan == null) throw const _Rollback(NotFoundFailure());
        return Ok(loan);
      });
    } on _Rollback catch (e) {
      return Err(e.failure);
    }
  });

  @override
  Future<Result<void>> delete(String id) => guardStorage(
    'loan.delete',
    () => _db.transaction<Result<void>>(() async {
      final loan = await (_db.select(
        _db.loans,
      )..where((l) => l.id.equals(id) & l.deletedAt.isNull())).getSingleOrNull();
      if (loan == null) return const Err(NotFoundFailure());
      final now = _clock.nowUtcMs();

      await (_db.update(_db.loans)..where((l) => l.id.equals(id))).write(
        LoansCompanion(deletedAt: Value(now), updatedAt: Value(now), syncState: const Value(1)),
      );
      await (_db.update(
        _db.loanInstallments,
      )..where((i) => i.loanId.equals(id) & i.deletedAt.isNull())).write(
        LoanInstallmentsCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
          syncState: const Value(1),
        ),
      );
      await (_db.update(
        _db.loanPayments,
      )..where((p) => p.loanId.equals(id) & p.deletedAt.isNull())).write(
        LoanPaymentsCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
          syncState: const Value(1),
        ),
      );
      await (_db.update(
        _db.transactions,
      )..where((t) => t.loanId.equals(id) & t.deletedAt.isNull())).write(
        TransactionsCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
          syncState: const Value(1),
        ),
      );
      await (_db.update(
        _db.accounts,
      )..where((a) => a.id.equals(loan.accountId) & a.deletedAt.isNull())).write(
        AccountsCompanion(deletedAt: Value(now), updatedAt: Value(now), syncState: const Value(1)),
      );
      return const Ok(null);
    }),
  );

  // -------------------------------------------------------------- helpers

  /// Validates [input] and gathers what the write needs. Must run inside the
  /// caller's DB transaction.
  Future<Result<_Prepared>> _prepare(LoanDraft input) async {
    final d = input.copyWith(
      name: input.name.trim(),
      counterpartyName: _blankToNull(input.counterpartyName),
      notes: _blankToNull(input.notes),
    );
    // Loan accounts are managed internally: never a payment account.
    final rows =
        await (_db.select(_db.accounts)..where(
              (a) => a.deletedAt.isNull() & a.type.isNotIn(const ['loanPayable', 'loanReceivable']),
            ))
            .get();
    final facts = <String, AccountFacts>{
      for (final a in rows) a.id: (currencyCode: a.currencyCode, isArchived: a.isArchived),
    };
    final errors = LoanValidator.validate(d, accounts: facts);
    if (errors.isNotEmpty) return Err(ValidationFailure(errors));

    final term = d.termCount;
    final firstDueOn =
        d.firstDueOn ?? Amortization.firstDueOnDefault(d.frequency, d.intervalDays, d.startOn);
    final plan = term == null
        ? const <PlannedInstallment>[]
        : Amortization.plan(
            principalMinor: d.principalMinor,
            rateBp: d.interestRateBp,
            method: d.interestMethod,
            frequency: d.frequency,
            intervalDays: d.intervalDays,
            termCount: term,
            firstDueOn: firstDueOn,
          );
    final remaining = d.alreadyPaidCount > 0
        ? Amortization.remainingAfter(plan, d.alreadyPaidCount)
        : d.principalMinor;
    final paymentId = d.paymentAccountId;
    final payment = paymentId == null ? null : rows.firstWhere((a) => a.id == paymentId);
    return Ok(_Prepared(d, plan, remaining, payment));
  }

  /// Builds the disbursement transfer, or null when none is recorded.
  /// Cross-currency: `amountMinor` is in the source account's currency,
  /// `toAmountMinor` in the destination's.
  Future<Result<TransactionDraft?>> _disbursementDraft(
    _Prepared p,
    String loanAccountId,
    String loanId,
    String? existingTxId,
  ) async {
    final d = p.draft;
    final payment = p.payment;
    if (!d.recordDisbursement || payment == null) return const Ok(null);

    final payable = d.direction == LoanDirection.payable;
    final crossCurrency = payment.currencyCode != d.currencyCode;
    final accountAmount = crossCurrency ? d.disbursementAccountAmountMinor! : d.principalMinor;
    final sourceCurrency = payable ? d.currencyCode : payment.currencyCode;

    int? rateE8;
    final base = (await _db.select(_db.userSettings).getSingle()).baseCurrency;
    if (sourceCurrency != base) {
      final rate = await _txs.rateOnOrBefore(sourceCurrency, base, d.startOn);
      if (rate == null) return const Err(_missingRate);
      rateE8 = rate.rateE8;
    }

    final day = LocalDates.parse(d.startOn);
    return Ok(
      TransactionDraft(
        id: existingTxId,
        kind: TransactionKind.transfer,
        accountId: payable ? loanAccountId : payment.id,
        toAccountId: payable ? payment.id : loanAccountId,
        amountMinor: payable ? d.principalMinor : accountAmount,
        toAmountMinor: crossCurrency ? (payable ? accountAmount : d.principalMinor) : null,
        fxRateE8: rateE8,
        occurredAt: DateTime(day.year, day.month, day.day, 12),
        description: d.name,
        loanId: loanId,
      ),
    );
  }

  Future<void> _writeTx(TransactionDraft draft) async {
    final saved = await _txs.writeInCurrentTransaction(draft);
    if (saved is Err<String>) throw _Rollback(saved.failure);
  }

  AccountsCompanion _accountCompanion(
    _Prepared p,
    String id,
    bool carriesOpeningBalance,
    int now,
    int? createdAt,
  ) {
    final d = p.draft;
    final payable = d.direction == LoanDirection.payable;
    final opening = carriesOpeningBalance ? (payable ? -p.remaining : p.remaining) : 0;
    return AccountsCompanion(
      id: createdAt == null ? const Value.absent() : Value(id),
      name: Value(d.name),
      type: Value(payable ? 'loanPayable' : 'loanReceivable'),
      currencyCode: Value(d.currencyCode),
      openingBalanceMinor: Value(opening),
      openingDate: Value(d.startOn),
      createdAt: createdAt == null ? const Value.absent() : Value(createdAt),
      updatedAt: Value(now),
      syncState: const Value(1),
    );
  }

  LoansCompanion _loanCompanion(LoanDraft d, String accountId, String? counterpartyId) =>
      LoansCompanion(
        name: Value(d.name),
        direction: Value(d.direction.name),
        counterpartyId: Value(counterpartyId),
        accountId: Value(accountId),
        paymentAccountId: Value(d.paymentAccountId),
        principalMinor: Value(d.principalMinor),
        currencyCode: Value(d.currencyCode),
        interestRateBp: Value(d.interestRateBp),
        interestMethod: Value(d.interestMethod.name),
        startOn: Value(d.startOn),
        termCount: Value(d.termCount),
        frequency: Value(d.frequency.name),
        intervalDays: Value(d.intervalDays),
        firstDueOn: Value(d.firstDueOn),
        status: const Value('active'),
        notes: Value(d.notes),
      );

  Future<void> _insertInstallments(String loanId, _Prepared p, int now) async {
    for (final row in p.plan) {
      final paid = row.seq <= p.draft.alreadyPaidCount;
      await _db
          .into(_db.loanInstallments)
          .insert(
            LoanInstallmentsCompanion.insert(
              id: _ids.next(),
              createdAt: now,
              updatedAt: now,
              loanId: loanId,
              seq: row.seq,
              dueOn: row.dueOn,
              principalMinor: row.principalMinor,
              interestMinor: row.interestMinor,
              paidMinor: Value(paid ? row.principalMinor + row.interestMinor : 0),
              status: Value(paid ? 'paid' : 'due'),
            ),
          );
    }
  }

  Future<String?> _counterpartyId(String? name) =>
      name == null ? Future.value() : _counterparties.findOrCreate(name, CounterpartyType.person);

  bool _termsChanged(LoanRow e, LoanDraft d) =>
      e.principalMinor != d.principalMinor ||
      e.interestRateBp != d.interestRateBp ||
      e.interestMethod != d.interestMethod.name ||
      e.termCount != d.termCount ||
      e.frequency != d.frequency.name ||
      e.intervalDays != d.intervalDays ||
      e.startOn != d.startOn ||
      e.firstDueOn != d.firstDueOn ||
      e.currencyCode != d.currencyCode ||
      e.direction != d.direction.name;

  /// Installments marked paid when the loan was created: `paid` with no
  /// payment row pointing at them.
  Future<int> _creationPaidCount(String loanId) async {
    final i = _db.loanInstallments;
    final paid =
        await (_db.select(i)..where(
              (x) => x.loanId.equals(loanId) & x.deletedAt.isNull() & x.status.equals('paid'),
            ))
            .get();
    final linked =
        await (_db.select(_db.loanPayments)..where(
              (p) => p.loanId.equals(loanId) & p.deletedAt.isNull() & p.installmentId.isNotNull(),
            ))
            .map((p) => p.installmentId)
            .get();
    return paid.where((r) => !linked.contains(r.id)).length;
  }

  /// Payments that make the financial terms immutable.
  Future<bool> _hasTermPayments(String loanId) async {
    final p = _db.loanPayments;
    final count = p.id.count();
    final query = _db.selectOnly(p)
      ..addColumns([count])
      ..where(
        p.loanId.equals(loanId) &
            p.deletedAt.isNull() &
            p.kind.isIn(const ['installment', 'extra', 'writeOff']),
      );
    return ((await query.map((r) => r.read(count)).getSingle()) ?? 0) > 0;
  }

  Future<String?> _loanTransactionId(String loanId) async {
    final row =
        await (_db.select(_db.transactions)
              ..where((t) => t.loanId.equals(loanId) & t.deletedAt.isNull())
              ..limit(1))
            .getSingleOrNull();
    return row?.id;
  }

  static String? _blankToNull(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}

class _Prepared {
  const _Prepared(this.draft, this.plan, this.remaining, this.payment);

  /// Trimmed draft.
  final LoanDraft draft;
  final List<PlannedInstallment> plan;

  /// Principal still owed at [LoanDraft.startOn] (after already-paid ones).
  final int remaining;
  final AccountRow? payment;
}
