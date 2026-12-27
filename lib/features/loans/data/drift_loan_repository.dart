import 'dart:math' as math;

import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/balance_sql.dart';
import '../../../core/db/repository_guard.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/fx_converter.dart';
import '../../../core/money/money.dart';
import '../../../core/money/rounding.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/deterministic_ids.dart';
import '../../../core/utils/generated_stamp.dart';
import '../../../core/utils/id_generator.dart';
import '../../cards/data/card_charges_category.dart';
import '../../counterparties/domain/counterparty.dart';
import '../../transactions/data/drift_transaction_repository.dart';
import '../../transactions/domain/transaction_entry.dart';
import '../../transactions/domain/transaction_validator.dart';
import '../domain/amortization.dart';
import '../domain/card_plan_kind.dart';
import '../domain/loan.dart';
import '../domain/loan_repository.dart';
import '../domain/loan_schedule_changes.dart';
import '../domain/loan_terms_extra.dart';
import '../domain/loan_validator.dart';
import '../domain/payment_split.dart';
import 'insurance_category.dart';
import 'interest_category.dart';
import 'loan_terms_writer.dart';

const _termsLocked = ValidationFailure({
  'terms': 'Con pagos registrados solo puedes cambiar nombre, contraparte, cuenta de pago y notas',
});

const _rateChangesLocked = ValidationFailure({
  'terms': 'Deshaz primero los cambios de tasa para cambiar las condiciones del préstamo',
});

const _closingCostLocked = ValidationFailure({
  'closingCost': 'Los gastos de cierre no se pueden cambiar después de crear el préstamo',
});

const _closingCostCurrency = ValidationFailure({
  'closingCost': 'La cuenta de pago debe usar la moneda del préstamo para los gastos de cierre',
});

const _cardPlanLocked = ValidationFailure({
  'card': 'La tarjeta y el tipo de plan no se pueden cambiar',
});

const _missingCategory = ValidationFailure({
  'purchaseCategory': 'Selecciona una categoría de gasto',
});

const _missingRate = ValidationFailure({'fxRate': 'Falta la tasa de cambio'});

const _amountPositive = ValidationFailure({'amount': 'El monto debe ser mayor que cero'});

const _noInstallment = ValidationFailure({'installment': 'No hay cuotas pendientes'});

const _overdueBeforePayoff = ValidationFailure({'amount': loanOverdueBeforePayoffMessage});

const _unreasonableAccountAmount = ValidationFailure({
  'accountAmount': 'El monto en la cuenta no es razonable',
});

/// Transaction ids written by one payment.
typedef _TxIds = ({String? principal, String? interest, String? insurance, String? fee});

/// A payment the app posts by itself: the installment it pays, its number in
/// the installment's series (see [DeterministicIds.installmentPayment]) and the
/// stamp of its new rows (see [GeneratedStamp]).
typedef _Generated = ({String installmentId, int n, int stamp});

/// What [DriftLoanRepository._postNextCardInstallment] did.
enum _AutoPost { posted, settled, nothing }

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

  late final LoanTermsWriter _terms = LoanTermsWriter(_db, _ids);

  /// Loan row + counterparty name + hidden-account balance (computed like
  /// the account balance query). Values are bound as parameters.
  static const String _loanSelect =
      '''
SELECT l.*, c.name AS counterparty_name,
  $accountBalanceSql
  AS balance_minor,
  (SELECT CASE l.direction WHEN 'payable' THEN t.to_amount_minor ELSE t.amount_minor END
     FROM transactions t
     WHERE t.loan_id = l.id AND t.kind = 'transfer' AND t.deleted_at IS NULL
       AND t.id NOT IN (SELECT p.principal_tx_id FROM loan_payments p WHERE p.principal_tx_id IS NOT NULL)
       AND t.id NOT IN (SELECT p.interest_tx_id FROM loan_payments p WHERE p.interest_tx_id IS NOT NULL)
       AND t.id NOT IN (SELECT p.fee_tx_id FROM loan_payments p WHERE p.fee_tx_id IS NOT NULL)
     ORDER BY t.created_at LIMIT 1) AS disbursement_account_amount_minor,
  (SELECT t.category_id FROM transactions t
     WHERE t.loan_id = l.id AND t.kind = 'expense' AND t.deleted_at IS NULL
       AND l.card_plan_kind = 'installmentPurchase'
       AND t.id NOT IN (SELECT p.interest_tx_id FROM loan_payments p WHERE p.interest_tx_id IS NOT NULL)
       AND t.id NOT IN (SELECT p.fee_tx_id FROM loan_payments p WHERE p.fee_tx_id IS NOT NULL)
       AND t.id NOT IN (SELECT p.insurance_tx_id FROM loan_payments p WHERE p.insurance_tx_id IS NOT NULL)
     ORDER BY t.created_at LIMIT 1) AS purchase_category_id
FROM loans l
JOIN accounts a ON a.id = l.account_id
LEFT JOIN counterparties c ON c.id = l.counterparty_id
''';

  Set<TableInfo<Table, dynamic>> get _loanReads => {
    _db.loans,
    _db.accounts,
    _db.transactions,
    _db.loanPayments,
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

  @override
  Stream<List<Loan>> watchCardPlans(String cardAccountId) => _db
      .customSelect(
        '${_loanSelect}WHERE l.card_account_id = ?1 AND l.deleted_at IS NULL '
        'ORDER BY l.start_on DESC, l.name COLLATE NOCASE',
        variables: [Variable.withString(cardAccountId)],
        readsFrom: _loanReads,
      )
      .watch()
      .map((rows) => [for (final r in rows) _mapLoan(r)]);

  @override
  Stream<List<LoanRateChange>> watchRateChanges(String loanId) => _terms.watchRateChanges(loanId);

  @override
  Stream<List<LoanInsurance>> watchInsurances(String loanId) => _terms.watchInsurances(loanId);

  @override
  Stream<List<LoanGuarantee>> watchGuarantees(String loanId) => _terms.watchGuarantees(loanId);

  @override
  Stream<Map<String, int>> watchCommittedByAccount() => _terms.watchCommittedByAccount();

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
      hasDisbursement: q.readNullable<int>('disbursement_account_amount_minor') != null,
      disbursementAccountAmountMinor: q.readNullable<int>('disbursement_account_amount_minor'),
      rateEntry: RateEntry.values.byName(r.rateEntry),
      closingCostMinor: r.closingCostMinor,
      lateFeeKind: LateFeeKind.values.byName(r.lateFeeKind),
      lateFeeBp: r.lateFeeBp,
      lateFeeMinor: r.lateFeeMinor,
      lateGraceDays: r.lateGraceDays,
      prepayPenaltyBp: r.prepayPenaltyBp,
      prepayPenaltyMonths: r.prepayPenaltyMonths,
      collateralKind: CollateralKind.values.byName(r.collateralKind),
      collateralNote: r.collateralNote,
      cardAccountId: r.cardAccountId,
      cardPlanKind: r.cardPlanKind == null ? null : CardPlanKind.values.byName(r.cardPlanKind!),
      disbursementAccountId: r.disbursementAccountId,
      purchaseCategoryId: q.readNullable<String>('purchase_category_id'),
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
    insuranceMinor: r.insuranceMinor,
    paidMinor: r.paidMinor,
    status: InstallmentStatus.values.byName(r.status),
    autoPostSkipped: r.autoPostSkipped,
  );

  @override
  Stream<List<LoanPayment>> watchPayments(String loanId) {
    final p = _db.loanPayments;
    final i = _db.loanInstallments;
    // Same order as [_lastPayment].
    return (_db.select(p).join([leftOuterJoin(i, i.id.equalsExp(p.installmentId))])
          ..where(p.loanId.equals(loanId) & p.deletedAt.isNull())
          ..orderBy([
            OrderingTerm.asc(p.createdAt),
            OrderingTerm.asc(i.seq),
            OrderingTerm.asc(p.id),
          ]))
        .map((row) => row.readTable(p))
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
                insuranceTxId: r.insuranceTxId,
                kind: LoanPaymentKind.values.byName(r.kind),
                principalMinor: r.principalMinor,
                interestMinor: r.interestMinor,
                feeMinor: r.feeMinor,
                insuranceMinor: r.insuranceMinor,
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
        // The closing-cost expense is only written here, never on update.
        final payment = p.payment;
        if (p.draft.closingCostMinor > 0 &&
            payment != null &&
            payment.currencyCode != p.draft.currencyCode) {
          return const Err(_closingCostCurrency);
        }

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
        final insurances = await _terms.insertInsurances(loanId, p.draft.insurances, now);
        await _insertInstallments(loanId, p, insurances, now);
        await _terms.insertGuarantees(loanId, p.draft.guarantees, now);

        if (disbursementDraft != null) await _writeTx(disbursementDraft);
        await _syncPurchase(loanId, accountId, p, null);
        await _writeClosingCost(loanId, p, now);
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

        if (existing.closingCostMinor != d.closingCostMinor) return const Err(_closingCostLocked);
        if (existing.cardAccountId != d.cardAccountId ||
            existing.cardPlanKind != d.cardPlanKind?.name) {
          return const Err(_cardPlanLocked);
        }

        final storedInsurances = await _terms.insurances(id);
        final termsChanged =
            _termsChanged(existing, d) || _insurancesChanged(storedInsurances, d.insurances);
        final hasPayments = await _hasTermPayments(id);
        if (termsChanged && hasPayments) return const Err(_termsLocked);

        final storedTx = await _disbursementTx(id);
        final disbursementChange = _disbursementChange(existing, p, storedTx);
        // With payments the disbursement is history: a new payment account
        // only applies to future payments; toggling or re-amounting it is
        // a terms change.
        if (hasPayments &&
            (disbursementChange == _DisbursementChange.other ||
                existing.disbursementAccountId != d.disbursementAccountId)) {
          return const Err(_termsLocked);
        }
        final rewrite =
            termsChanged || (!hasPayments && disbursementChange != _DisbursementChange.none);
        // A rewrite rebuilds the rows from the loan's own rate: the rate
        // changes would no longer match them.
        if (rewrite && (await _terms.rateChanges(id)).isNotEmpty) {
          return const Err(_rateChangesLocked);
        }

        final now = _clock.nowUtcMs();
        final accountId = existing.accountId;

        if (!rewrite) {
          final counterpartyId = await _counterpartyId(d.counterpartyName);
          await (_db.update(_db.loans)..where((l) => l.id.equals(id))).write(
            LoansCompanion(
              name: Value(d.name),
              counterpartyId: Value(counterpartyId),
              paymentAccountId: Value(d.paymentAccountId),
              notes: Value(d.notes),
              rateEntry: Value(d.rateEntry.name),
              lateFeeKind: Value(d.lateFeeKind.name),
              lateFeeBp: Value(d.lateFeeBp),
              lateFeeMinor: Value(d.lateFeeMinor),
              lateGraceDays: Value(d.lateGraceDays),
              prepayPenaltyBp: Value(d.prepayPenaltyBp),
              prepayPenaltyMonths: Value(d.prepayPenaltyMonths),
              collateralKind: Value(d.collateralKind.name),
              collateralNote: Value(d.collateralNote),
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
          await _syncPurchase(id, accountId, p, await _purchaseTx(id));
        } else {
          final existingTx = storedTx?.id;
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
          final insurances = await _terms.replaceInsurances(id, d.insurances, now);
          await _insertInstallments(id, p, insurances, now, regenerate: true);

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
          await _syncPurchase(id, accountId, p, await _purchaseTx(id));
        }
        if (_guaranteesChanged(await _terms.guarantees(id), d.guarantees)) {
          await _terms.replaceGuarantees(id, d.guarantees, now);
          await _touchLoan(id, now);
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
      await _terms.deleteAll(id, now);
      return const Ok(null);
    }),
  );

  // ------------------------------------------------------------- payments

  @override
  Future<Result<String>> payInstallment(
    String loanId, {
    required SplitParts parts,
    required String paidOn,
    int extraPrincipalMinor = 0,
    ExtraPaymentMode extraMode = ExtraPaymentMode.reduceTerm,
    int extraFeeMinor = 0,
    int? accountAmountMinor,
    int? fxRateE8,
  }) => _payInstallment(
    loanId,
    parts: parts,
    paidOn: paidOn,
    extraPrincipalMinor: extraPrincipalMinor,
    extraMode: extraMode,
    extraFeeMinor: extraFeeMinor,
    accountAmountMinor: accountAmountMinor,
    fxRateE8: fxRateE8,
    byUser: true,
  );

  /// Without [byUser] (the automatic posting of card plans) the payment and
  /// its transactions get ids derived from the installment and [autoPaymentN],
  /// and every stamp loses to what the user did on another device (see
  /// [GeneratedStamp]).
  Future<Result<String>> _payInstallment(
    String loanId, {
    required SplitParts parts,
    required String paidOn,
    int extraPrincipalMinor = 0,
    ExtraPaymentMode extraMode = ExtraPaymentMode.reduceTerm,
    int extraFeeMinor = 0,
    int? accountAmountMinor,
    int? fxRateE8,
    required bool byUser,
    int autoPaymentN = 0,
  }) => _run('loan.payInstallment', () async {
    final c = await _paymentContext(loanId, paidOn, accountAmountMinor);
    if (!_hasInstallments(c.row)) throw const _Rollback(_noInstallment);
    _checkParts(parts);
    if (c.row.direction == LoanDirection.receivable.name && parts.insuranceMinor > 0) {
      throw const _Rollback(
        ValidationFailure({'insurance': 'Un préstamo que te deben no lleva seguro'}),
      );
    }
    final hasExtra = extraPrincipalMinor > 0;
    if (extraPrincipalMinor < 0 || extraFeeMinor < 0 || (!hasExtra && extraFeeMinor > 0)) {
      throw const _Rollback(_amountPositive);
    }
    // The late fee / penalty is outside the installment: it never counts
    // toward `paidMinor` or the installment status.
    final total = parts.insuranceMinor + parts.interestMinor + parts.principalMinor;
    final inst = await _oldestOpen(loanId);
    if (inst == null) throw const _Rollback(_noInstallment);
    final left = _total(inst) - inst.paidMinor;
    // Each part is bounded by what is left of it, so a row is never marked
    // paid while principal (or interest) is still owed on it.
    final paidParts = _paidParts(inst, await _recordedParts(loanId));
    final overPart = PaymentSplit.overRemaining(
      _mapInstallment(inst),
      parts,
      paid: paidParts,
    ).isNotEmpty;
    final remaining = c.loan.remainingPrincipalMinor;
    if (total > left || overPart || parts.principalMinor > remaining) {
      throw const _Rollback(
        ValidationFailure({'amount': 'El pago supera lo que falta de la cuota'}),
      );
    }
    if (extraPrincipalMinor > remaining - parts.principalMinor) {
      throw const _Rollback(ValidationFailure({'amount': 'El abono supera el capital pendiente'}));
    }
    if (hasExtra && extraPrincipalMinor == remaining - parts.principalMinor) {
      await _checkNoOverdueBeforePayoff(
        loanId,
        paidOn,
        paying: (id: inst.id, paidMinor: inst.paidMinor + total),
      );
    }

    // One account amount covers both payments: split by loan-currency totals,
    // the extra takes the residue so the movements add up exactly.
    final instTotal = total + parts.feeMinor;
    var instAccount = accountAmountMinor;
    int? extraAccount;
    if (hasExtra && accountAmountMinor != null) {
      final extraTotal = extraPrincipalMinor + extraFeeMinor;
      instAccount = divRoundHalfEven(
        BigInt.from(accountAmountMinor) * BigInt.from(instTotal),
        BigInt.from(instTotal + extraTotal),
      ).toInt();
      extraAccount = accountAmountMinor - instAccount;
      if (instAccount <= 0 || extraAccount <= 0) throw const _Rollback(_unreasonableAccountAmount);
    }

    final now = _clock.nowUtcMs();
    final generated = byUser
        ? null
        : (
            installmentId: inst.id,
            n: autoPaymentN,
            stamp: GeneratedStamp.of(dueOn: inst.dueOn, sourceUpdatedAt: c.row.updatedAt),
          );
    final instStamp = byUser ? now : GeneratedStamp.after(inst.updatedAt);
    final loanStamp = byUser ? now : GeneratedStamp.after(c.row.updatedAt);
    _clock
      ..observe(instStamp)
      ..observe(loanStamp);
    final txIds = await _writePaymentTxs(
      c,
      parts,
      paidOn,
      instAccount,
      fxRateE8,
      now,
      generated: generated,
    );
    final paymentId = await _insertPayment(
      c.row.id,
      LoanPaymentKind.installment,
      paidOn,
      parts,
      txIds,
      now,
      installmentId: inst.id,
      generated: generated,
      loanStamp: loanStamp,
    );
    final paid = inst.paidMinor + total;
    await _updateInstallment(
      inst.id,
      instStamp,
      paidMinor: paid,
      // Paying it by hand (again) puts a row the user had undone back in the
      // automatic posting.
      autoPostSkipped: inst.autoPostSkipped ? false : null,
      status: _statusFor(paid, _total(inst)),
    );
    if (hasExtra) {
      await _recordExtra(
        c,
        principalMinor: extraPrincipalMinor,
        feeMinor: extraFeeMinor,
        remainingBefore: remaining - parts.principalMinor,
        mode: extraMode,
        paidOn: paidOn,
        accountAmountMinor: extraAccount,
        fxRateE8: fxRateE8,
        // Strictly later instant: the extra sorts after its installment
        // payment (undo order) and its replanned rows (`updatedAt`) are
        // told apart from the installment row.
        now: now + 1,
      );
    }
    await _syncPaidStatus(c.row.id, loanStamp);
    return paymentId;
  });

  @override
  Future<Result<String>> payExtra(
    String loanId, {
    required int principalMinor,
    required ExtraPaymentMode mode,
    required String paidOn,
    int feeMinor = 0,
    int? accountAmountMinor,
    int? fxRateE8,
  }) => _run('loan.payExtra', () async {
    final c = await _paymentContext(loanId, paidOn, accountAmountMinor);
    if (!_hasInstallments(c.row)) {
      throw const _Rollback(
        ValidationFailure({'term': 'En un préstamo sin plazo usa "Registrar abono"'}),
      );
    }
    if (principalMinor <= 0 || feeMinor < 0) throw const _Rollback(_amountPositive);
    final remaining = c.loan.remainingPrincipalMinor;
    if (remaining <= 0) throw const _Rollback(_amountPositive);

    // Capped at what is still owed; a cross-currency account amount is
    // scaled by the same fraction (half-even).
    final applied = principalMinor < remaining ? principalMinor : remaining;
    if (applied == remaining) await _checkNoOverdueBeforePayoff(loanId, paidOn);
    var accountAmount = accountAmountMinor;
    if (accountAmount != null && applied < principalMinor) {
      accountAmount = divRoundHalfEven(
        BigInt.from(accountAmount) * BigInt.from(applied + feeMinor),
        BigInt.from(principalMinor + feeMinor),
      ).toInt();
    }
    final now = _clock.nowUtcMs();
    final paymentId = await _recordExtra(
      c,
      principalMinor: applied,
      feeMinor: feeMinor,
      remainingBefore: remaining,
      mode: mode,
      paidOn: paidOn,
      accountAmountMinor: accountAmount,
      fxRateE8: fxRateE8,
      now: now,
    );
    await _syncPaidStatus(c.row.id, now);
    return paymentId;
  });

  /// Whether the loan has installments to pay: a term, or interest-only
  /// (open-ended, rows created by horizon).
  static bool _hasInstallments(LoanRow row) =>
      row.termCount != null || row.interestMethod == InterestMethod.interestOnly.name;

  static bool _isInterestOnly(LoanRow row) =>
      row.interestMethod == InterestMethod.interestOnly.name;

  /// A principal movement on [paidOn] that clears the loan skips every unpaid
  /// row, so it is refused while a row due on or before [paidOn] is still
  /// owed (`due` / `partial`): overdue installments stay owed. [paying] is the
  /// installment paid in the same call, with its `paidMinor` after it.
  /// Runs before any write.
  Future<void> _checkNoOverdueBeforePayoff(
    String loanId,
    String paidOn, {
    ({String id, int paidMinor})? paying,
  }) async {
    for (final r in await _openRows(loanId)) {
      if (r.dueOn.compareTo(paidOn) > 0) continue;
      final paid = r.id == paying?.id ? paying!.paidMinor : r.paidMinor;
      if (paid < _total(r)) throw const _Rollback(_overdueBeforePayoff);
    }
  }

  /// Writes the movements and the `extra` payment of [principalMinor] (already
  /// capped) with the optional penalty [feeMinor], then recomputes the open
  /// installments. Returns the payment id.
  Future<String> _recordExtra(
    _PaymentContext c, {
    required int principalMinor,
    required int feeMinor,
    required int remainingBefore,
    required ExtraPaymentMode mode,
    required String paidOn,
    required int? accountAmountMinor,
    required int? fxRateE8,
    required int now,
  }) async {
    final parts = (
      feeMinor: feeMinor,
      insuranceMinor: 0,
      interestMinor: 0,
      principalMinor: principalMinor,
    );
    final txIds = await _writePaymentTxs(c, parts, paidOn, accountAmountMinor, fxRateE8, now);
    final paymentId = await _insertPayment(
      c.row.id,
      LoanPaymentKind.extra,
      paidOn,
      parts,
      txIds,
      now,
    );
    if (_isInterestOnly(c.row)) {
      await _recalcInterestOnly(c.row.id, now, after: paidOn);
    } else {
      await _replanAfterExtra(c.row, remainingBefore - principalMinor, mode, now);
    }
    return paymentId;
  }

  @override
  Future<Result<String>> recordUnscheduled(
    String loanId, {
    required int principalMinor,
    int interestMinor = 0,
    required String paidOn,
    int? accountAmountMinor,
    int? fxRateE8,
  }) => _run('loan.recordUnscheduled', () async {
    final c = await _paymentContext(loanId, paidOn, accountAmountMinor);
    if (c.row.termCount != null) {
      throw const _Rollback(
        ValidationFailure({'term': 'Solo para préstamos sin plazo; usa "Registrar pago"'}),
      );
    }
    final parts = (
      feeMinor: 0,
      insuranceMinor: 0,
      interestMinor: interestMinor,
      principalMinor: principalMinor,
    );
    _checkParts(parts);
    if (_isInterestOnly(c.row) && interestMinor > 0) {
      throw const _Rollback(
        ValidationFailure({'interest': 'El rédito de este préstamo se paga con "Registrar pago"'}),
      );
    }
    if (principalMinor > c.loan.remainingPrincipalMinor) {
      throw const _Rollback(ValidationFailure({'amount': 'El abono supera el capital pendiente'}));
    }
    if (principalMinor > 0 && principalMinor == c.loan.remainingPrincipalMinor) {
      await _checkNoOverdueBeforePayoff(loanId, paidOn);
    }

    final now = _clock.nowUtcMs();
    final txIds = await _writePaymentTxs(c, parts, paidOn, accountAmountMinor, fxRateE8, now);
    // The schema has no "unscheduled" kind: an extra with no installment.
    final paymentId = await _insertPayment(
      c.row.id,
      LoanPaymentKind.extra,
      paidOn,
      parts,
      txIds,
      now,
    );
    if (_isInterestOnly(c.row) && principalMinor > 0) {
      await _recalcInterestOnly(c.row.id, now, after: paidOn);
    }
    await _syncPaidStatus(c.row.id, now);
    return paymentId;
  });

  @override
  Future<Result<void>> writeOff(String loanId) => _run('loan.writeOff', () async {
    final row = await _activeLoanRow(loanId);
    if (row.direction != LoanDirection.receivable.name) {
      throw const _Rollback(
        ValidationFailure({'direction': 'Solo un préstamo que te deben se puede dar por perdido'}),
      );
    }
    final loan = await _loadLoan(loanId);
    final remaining = loan?.remainingPrincipalMinor ?? 0;
    if (remaining <= 0) throw const _Rollback(_amountPositive);

    final today = LocalDates.format(_clock.now());
    final latest = await _latestPaidOn(loanId);
    // Same default as the payment sheets: max(today, latest paid date).
    final paidOn = (latest != null && latest.compareTo(today) > 0) ? latest : today;
    final base = await _baseCurrency();
    final rate = await _rateFor(row.currencyCode, base, paidOn, null, null);

    final now = _clock.nowUtcMs();
    final day = LocalDates.parse(paidOn);
    // An adjustment, not an expense: giving up a loan is not spending.
    final adjustmentId = await _writeTx(
      TransactionDraft(
        kind: TransactionKind.adjustment,
        accountId: row.accountId,
        amountMinor: -remaining,
        fxRateE8: rate,
        occurredAt: DateTime(day.year, day.month, day.day, 12),
        description: row.name,
        loanId: loanId,
      ),
    );
    await _insertPayment(
      loanId,
      LoanPaymentKind.writeOff,
      paidOn,
      (feeMinor: 0, insuranceMinor: 0, interestMinor: 0, principalMinor: remaining),
      (principal: adjustmentId, interest: null, insurance: null, fee: null),
      now,
    );
    await _setLoanStatus(loanId, LoanStatus.writtenOff, now);
  });

  @override
  Future<Result<void>> deleteLastPayment(String loanId) => _run('loan.deleteLastPayment', () async {
    final row = await (_db.select(
      _db.loans,
    )..where((l) => l.id.equals(loanId) & l.deletedAt.isNull())).getSingleOrNull();
    if (row == null) throw const _Rollback(NotFoundFailure());
    final last = await _lastPayment(loanId);
    if (last == null) throw const _Rollback(NotFoundFailure('No hay pagos para borrar'));
    final now = _clock.nowUtcMs();

    final txIds = [
      last.principalTxId,
      last.interestTxId,
      last.insuranceTxId,
      last.feeTxId,
    ].whereType<String>();
    if (txIds.isNotEmpty) {
      await (_db.update(
        _db.transactions,
      )..where((t) => t.id.isIn(txIds) & t.loanId.equals(loanId) & t.deletedAt.isNull())).write(
        TransactionsCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
          syncState: const Value(1),
        ),
      );
    }
    await (_db.update(_db.loanPayments)..where((p) => p.id.equals(last.id))).write(
      LoanPaymentsCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncState: const Value(1),
      ),
    );
    await _touchLoan(loanId, now);

    final installmentId = last.installmentId;
    switch (LoanPaymentKind.values.byName(last.kind)) {
      case LoanPaymentKind.installment:
        if (installmentId != null) {
          final inst = await (_db.select(
            _db.loanInstallments,
          )..where((i) => i.id.equals(installmentId))).getSingle();
          // The fee never counted toward paidMinor, so undo leaves it alone.
          final applied = last.principalMinor + last.interestMinor + last.insuranceMinor;
          final paid = inst.paidMinor > applied ? inst.paidMinor - applied : 0;
          await _updateInstallment(
            inst.id,
            now,
            paidMinor: paid,
            // A card plan row the user undoes is not posted again by itself.
            autoPostSkipped: row.cardAccountId != null ? true : null,
            status: _statusFor(paid, _total(inst)),
          );
        }
      case LoanPaymentKind.extra:
        if (installmentId == null && row.termCount != null) {
          await _revertExtra(row, last.createdAt, last.principalMinor, now);
        }
      case LoanPaymentKind.writeOff:
        await _setLoanStatus(loanId, LoanStatus.active, now);
      case LoanPaymentKind.disbursement:
      case LoanPaymentKind.closingCost:
        // Never selected by _lastPayment.
        break;
    }
    // Interest-only interest depends on the principal left: recompute the
    // open rows the undone payment repriced (due after its date).
    if (_isInterestOnly(row)) await _recalcInterestOnly(loanId, now, after: last.paidOn);
    await _syncPaidStatus(loanId, now);
  });

  // ------------------------------------------------- rate and insurance changes

  @override
  Future<Result<void>> changeRate(
    String loanId, {
    required String effectiveOn,
    required int rateBp,
  }) => _run('loan.changeRate', () async {
    final row = await _activeLoanRow(loanId);
    if (row.interestMethod == InterestMethod.none.name) {
      throw const _Rollback(ValidationFailure({'rate': 'Un préstamo sin interés no tiene tasa'}));
    }
    if (!_isDate(effectiveOn)) {
      throw const _Rollback(ValidationFailure({'effectiveOn': 'Fecha no válida'}));
    }
    if (effectiveOn.compareTo(row.startOn) < 0) {
      throw const _Rollback(
        ValidationFailure({'effectiveOn': 'La fecha no puede ser anterior al inicio del préstamo'}),
      );
    }
    final minRate = _isInterestOnly(row) ? 1 : 0;
    if (rateBp < minRate || rateBp > LoanValidator.maxRateBp) {
      throw const _Rollback(ValidationFailure({'rate': 'La tasa no es válida'}));
    }
    final changes = await _terms.rateChanges(loanId);
    if (changes.any((c) => c.effectiveOn == effectiveOn)) {
      throw const _Rollback(
        ValidationFailure({'effectiveOn': 'Ya hay un cambio de tasa en esa fecha'}),
      );
    }
    if (changes.any((c) => c.effectiveOn.compareTo(effectiveOn) > 0)) {
      throw const _Rollback(
        ValidationFailure({'effectiveOn': 'Debe ser posterior al último cambio de tasa'}),
      );
    }
    final now = _clock.nowUtcMs();
    await _terms.insertRateChange(loanId, effectiveOn, rateBp, now);
    await _touchLoan(loanId, now);
    await _repriceAfterRate(
      row,
      effectiveOn,
      rateBp,
      now,
      flatInterest: _flatInterestMove(row, changes, await _terms.rateChanges(loanId)),
    );
  });

  @override
  Future<Result<void>> undoLastRateChange(String loanId) => _run(
    'loan.undoLastRateChange',
    () async {
      final row = await _activeLoanRow(loanId);
      final changes = await _terms.rateChanges(loanId);
      if (changes.isEmpty) {
        throw const _Rollback(NotFoundFailure('No hay cambios de tasa para deshacer'));
      }
      final last = changes.last;
      final paidAfter =
          await (_db.select(_db.loanInstallments)..where(
                (i) =>
                    i.loanId.equals(loanId) &
                    i.deletedAt.isNull() &
                    i.dueOn.isBiggerThanValue(last.effectiveOn) &
                    i.paidMinor.isBiggerThanValue(0),
              ))
              .get();
      if (paidAfter.isNotEmpty) {
        throw const _Rollback(
          ValidationFailure({'rate': 'Ya hay pagos en cuotas posteriores a ese cambio de tasa'}),
        );
      }
      final now = _clock.nowUtcMs();
      await _terms.deleteRateChange(last.id, now);
      await _touchLoan(loanId, now);
      // Every remaining change is older, so the previous rate is the last
      // of them, else the loan's own.
      final previous = changes.length > 1 ? changes[changes.length - 2].rateBp : row.interestRateBp;
      await _repriceAfterRate(
        row,
        last.effectiveOn,
        previous,
        now,
        flatInterest: _flatInterestMove(row, changes, changes.sublist(0, changes.length - 1)),
        levelPaymentMinor: await _levelPaymentBefore(
          row,
          last.effectiveOn,
          changes.length > 1 ? changes[changes.length - 2].effectiveOn : null,
        ),
      );
    },
  );

  /// How much the own interest of each row (per seq) moves when the rate
  /// changes go from [before] to [after]. Adding the difference, instead of
  /// writing the new interest, keeps what a shorter term moved onto the row.
  /// Null for other methods.
  Map<int, int>? _flatInterestMove(
    LoanRow row,
    List<LoanRateChange> before,
    List<LoanRateChange> after,
  ) {
    final from = _flatInterest(row, before);
    final to = _flatInterest(row, after);
    if (from == null || to == null) return null;
    return {for (final MapEntry(key: seq, :value) in to.entries) seq: value - from[seq]!};
  }

  /// Per-seq interest of a flat loan with [changes] and no extra payments:
  /// that of the original plan (its total is spread with remainders on the
  /// first rows), and from each change on, one period at its rate on the
  /// original principal. Null for other methods.
  Map<int, int>? _flatInterest(LoanRow row, List<LoanRateChange> changes) {
    final term = row.termCount;
    if (term == null || row.interestMethod != InterestMethod.flat.name) return null;
    final frequency = LoanFrequency.values.byName(row.frequency);
    final plan = Amortization.plan(
      principalMinor: row.principalMinor,
      rateBp: row.interestRateBp,
      method: InterestMethod.flat,
      frequency: frequency,
      intervalDays: row.intervalDays,
      termCount: term,
      firstDueOn:
          row.firstDueOn ??
          Amortization.firstDueOnDefault(frequency, row.intervalDays, row.startOn),
    );
    int own(PlannedInstallment p) => changes.any((c) => c.effectiveOn.compareTo(p.dueOn) < 0)
        ? Amortization.periodInterest(
            balanceMinor: row.principalMinor,
            rateBp: LoanScheduleChanges.rateFor(p.dueOn, row.interestRateBp, changes),
            frequency: frequency,
            intervalDays: row.intervalDays,
          )
        : p.interestMinor;
    return {for (final p in plan) p.seq: own(p)};
  }

  /// Level payment (principal + interest) of the schedule in force before a
  /// rate change at [effectiveOn], so undoing it rebuilds the same rows: that
  /// of the installment just before it (if it belongs to the schedule of the
  /// earlier change at [previousChangeOn], when there is one) or, with no
  /// installment before and no earlier change, the payment the loan was
  /// created with. Null when it cannot be known (re-derived instead).
  Future<int?> _levelPaymentBefore(
    LoanRow row,
    String effectiveOn,
    String? previousChangeOn,
  ) async {
    final before =
        await (_db.select(_db.loanInstallments)
              ..where(
                (i) =>
                    i.loanId.equals(row.id) &
                    i.deletedAt.isNull() &
                    i.dueOn.isSmallerOrEqualValue(effectiveOn),
              )
              ..orderBy([(i) => OrderingTerm.desc(i.seq)])
              ..limit(1))
            .getSingleOrNull();
    if (before != null) {
      if (previousChangeOn != null && before.dueOn.compareTo(previousChangeOn) <= 0) return null;
      return before.principalMinor + before.interestMinor;
    }
    final term = row.termCount;
    if (previousChangeOn != null || term == null) return null;
    final frequency = LoanFrequency.values.byName(row.frequency);
    final plan = Amortization.plan(
      principalMinor: row.principalMinor,
      rateBp: row.interestRateBp,
      method: InterestMethod.values.byName(row.interestMethod),
      frequency: frequency,
      intervalDays: row.intervalDays,
      termCount: term,
      firstDueOn:
          row.firstDueOn ??
          Amortization.firstDueOnDefault(frequency, row.intervalDays, row.startOn),
    );
    return plan.first.principalMinor + plan.first.interestMinor;
  }

  /// Rebuilds the unpaid `due` installments after [effectiveOn] for [rateBp]:
  /// the whole schedule for french / flat, the interest of each row for
  /// interest-only. Paid and partly paid rows are never touched.
  /// [flatInterest] is the [_flatInterestMove] of a flat loan.
  Future<void> _repriceAfterRate(
    LoanRow row,
    String effectiveOn,
    int rateBp,
    int now, {
    int? levelPaymentMinor,
    Map<int, int>? flatInterest,
  }) async {
    if (_isInterestOnly(row)) {
      // Same boundary as rateFor: only rows due after the change; rédito
      // already due before it stays as it was owed.
      await _recalcInterestOnly(row.id, now, after: effectiveOn);
      return;
    }
    final loan = await _loadLoan(row.id);
    if (loan == null) throw const _Rollback(NotFoundFailure());
    final rows = [
      for (final r
          in await (_db.select(_db.loanInstallments)
                ..where((i) => i.loanId.equals(row.id) & i.deletedAt.isNull())
                ..orderBy([(i) => OrderingTerm.asc(i.seq)]))
              .get())
        r,
    ];
    final open = [
      for (final r in rows)
        if (r.status == InstallmentStatus.due.name &&
            r.paidMinor == 0 &&
            r.dueOn.compareTo(effectiveOn) > 0)
          r,
    ];
    final planned = LoanScheduleChanges.afterRateChange(
      installments: [for (final r in rows) _mapInstallment(r)],
      effectiveOn: effectiveOn,
      newRateBp: rateBp,
      loan: loan,
      remainingPrincipalMinor: open.fold<int>(0, (a, r) => a + r.principalMinor),
      levelPaymentMinor: levelPaymentMinor,
    );
    final bySeq = {for (final r in open) r.seq: r};
    for (final p in planned) {
      final r = bySeq[p.seq]!;
      final move = flatInterest?[p.seq];
      final interest = move == null ? p.interestMinor : math.max(0, r.interestMinor + move);
      if (r.principalMinor == p.principalMinor && r.interestMinor == interest) continue;
      await _updateInstallment(
        r.id,
        now,
        principalMinor: p.principalMinor,
        interestMinor: interest,
        status: InstallmentStatus.due,
      );
    }
  }

  @override
  Future<Result<void>> addInsurance(String loanId, LoanInsuranceDraft d) =>
      _run('loan.addInsurance', () async {
        final row = await _activeLoanRow(loanId);
        if (row.direction != LoanDirection.payable.name) {
          throw const _Rollback(
            ValidationFailure({'insurances': 'Los seguros solo aplican a lo que debes'}),
          );
        }
        // Same rule as the validator: a card plan never carries insurances.
        if (row.cardAccountId != null) {
          throw const _Rollback(
            ValidationFailure({'insurances': 'Un plan de tarjeta no lleva seguros'}),
          );
        }
        _checkInsuranceAmount(d.amountMinor);
        if ((d.label?.trim().length ?? 0) > LoanValidator.maxInsuranceLabel) {
          throw const _Rollback(
            ValidationFailure({'insurances': 'El nombre del seguro es demasiado largo'}),
          );
        }
        _checkInsuranceDate(d.effectiveOn, row);
        final now = _clock.nowUtcMs();
        await _terms.insertInsurances(loanId, [d], now);
        await _touchLoan(loanId, now);
        await _repriceInsurance(loanId, d.effectiveOn, now);
      });

  @override
  Future<Result<void>> changeInsuranceAmount(
    String insuranceId, {
    required int amountMinor,
    required String fromOn,
  }) => _run('loan.changeInsuranceAmount', () async {
    _checkInsuranceAmount(amountMinor);
    final (old, row) = await _openInsurance(insuranceId);
    _checkInsuranceDate(fromOn, row);
    if (fromOn.compareTo(old.effectiveOn) <= 0) {
      throw const _Rollback(
        ValidationFailure({'fromOn': 'Debe ser posterior al inicio del seguro'}),
      );
    }
    final now = _clock.nowUtcMs();
    await _terms.endInsurance(old.id, fromOn, now);
    await _terms.insertInsurances(row.id, [
      LoanInsuranceDraft(
        kind: InsuranceKind.values.byName(old.kind),
        label: old.label,
        amountMinor: amountMinor,
        effectiveOn: fromOn,
      ),
    ], now);
    await _touchLoan(row.id, now);
    await _repriceInsurance(row.id, fromOn, now);
  });

  @override
  Future<Result<void>> endInsurance(String insuranceId, {required String endsOn}) =>
      _run('loan.endInsurance', () async {
        final (ins, row) = await _openInsurance(insuranceId);
        _checkInsuranceDate(endsOn, row);
        if (endsOn.compareTo(ins.effectiveOn) <= 0) {
          throw const _Rollback(
            ValidationFailure({'endsOn': 'Debe ser posterior al inicio del seguro'}),
          );
        }
        final now = _clock.nowUtcMs();
        await _terms.endInsurance(ins.id, endsOn, now);
        await _touchLoan(row.id, now);
        await _repriceInsurance(row.id, endsOn, now);
      });

  /// The live, not yet ended insurance [id] with its active loan.
  Future<(LoanInsuranceRow, LoanRow)> _openInsurance(String id) async {
    final ins = await _terms.insuranceRow(id);
    if (ins == null) throw const _Rollback(NotFoundFailure());
    final row = await _activeLoanRow(ins.loanId);
    if (ins.endsOn != null) {
      throw const _Rollback(ValidationFailure({'insurance': 'Ese seguro ya terminó'}));
    }
    return (ins, row);
  }

  static void _checkInsuranceAmount(int amountMinor) {
    if (amountMinor <= 0 || amountMinor > kMaxAbsMinor) {
      throw const _Rollback(
        ValidationFailure({'amount': 'El monto del seguro debe ser mayor que cero'}),
      );
    }
  }

  static void _checkInsuranceDate(String date, LoanRow row) {
    if (!_isDate(date)) throw const _Rollback(ValidationFailure({'date': 'Fecha no válida'}));
    if (date.compareTo(row.startOn) < 0) {
      throw const _Rollback(
        ValidationFailure({'date': 'La fecha no puede ser anterior al inicio del préstamo'}),
      );
    }
  }

  /// Insurance due on the unpaid `due` installments from [fromOn] on, per the
  /// live policies. Paid and partly paid rows keep what they were charged.
  Future<void> _repriceInsurance(String loanId, String fromOn, int now) async {
    final insurances = await _terms.insurances(loanId);
    final rows =
        await (_db.select(_db.loanInstallments)..where(
              (i) =>
                  i.loanId.equals(loanId) &
                  i.deletedAt.isNull() &
                  i.status.equals(InstallmentStatus.due.name) &
                  i.paidMinor.equals(0) &
                  i.dueOn.isBiggerOrEqualValue(fromOn),
            ))
            .get();
    for (final r in rows) {
      final due = LoanScheduleChanges.insuranceFor(r.dueOn, insurances);
      if (due != r.insuranceMinor) {
        await _updateInstallment(r.id, now, insuranceMinor: due, status: InstallmentStatus.due);
      }
    }
  }

  // ------------------------------------------------ interest-only generation

  @override
  Future<int> ensureInterestOnlyInstallments({required String today}) => _db.transaction(() async {
    final todayDate = LocalDates.parse(today);
    final loans =
        await (_db.select(_db.loans)..where(
              (l) =>
                  l.deletedAt.isNull() &
                  l.status.equals(LoanStatus.active.name) &
                  l.interestMethod.equals(InterestMethod.interestOnly.name),
            ))
            .get();
    final now = _clock.nowUtcMs();
    var created = 0;
    for (final row in loans) {
      final loan = await _loadLoan(row.id);
      if (loan == null) continue;
      final loanStamp = GeneratedStamp.after(row.updatedAt);
      // Tombstoned rows (a shortened schedule) are not part of it: a seq that
      // comes back revives its own row below.
      final all = await (_db.select(
        _db.loanInstallments,
      )..where((i) => i.loanId.equals(row.id))).get();
      final existing = [
        for (final i in all)
          if (i.deletedAt == null) i,
      ];
      final tombstoned = {
        for (final i in all)
          if (i.deletedAt != null) i.seq: i,
      };
      final lastSeq = existing.fold<int>(0, (m, i) => i.seq > m ? i.seq : m);
      final insurances = await _terms.insurances(row.id);
      final changes = await _terms.rateChanges(row.id);
      // Generated from the first due date so a clamped month-end never
      // shifts the days of the later rows; only the missing ones are kept.
      final rows = LoanTermsWriter.interestOnlyUpToHorizon(
        remainingPrincipalMinor: loan.remainingPrincipalMinor,
        rateBp: loan.interestRateBp,
        frequency: loan.frequency,
        intervalDays: loan.intervalDays,
        firstDueOn:
            loan.firstDueOn ??
            Amortization.firstDueOnDefault(loan.frequency, loan.intervalDays, loan.startOn),
        startSeq: 1,
        today: todayDate,
        insurances: insurances,
      );
      var createdHere = 0;
      for (final r in rows.where((r) => r.seq > lastSeq)) {
        final interest = Amortization.periodInterest(
          balanceMinor: loan.remainingPrincipalMinor,
          rateBp: LoanScheduleChanges.rateFor(r.dueOn, loan.interestRateBp, changes),
          frequency: loan.frequency,
          intervalDays: loan.intervalDays,
        );
        final id = DeterministicIds.installment(row.id, r.seq);
        if (tombstoned[r.seq] case final old?) {
          final stamp = GeneratedStamp.after(old.updatedAt);
          _clock.observe(stamp);
          // The (loan, seq) index also covers tombstones: revive the row.
          await (_db.update(_db.loanInstallments)..where((i) => i.id.equals(id))).write(
            LoanInstallmentsCompanion(
              dueOn: Value(r.dueOn),
              principalMinor: const Value(0),
              interestMinor: Value(interest),
              feeMinor: const Value(0),
              insuranceMinor: Value(r.insuranceMinor),
              paidMinor: const Value(0),
              status: const Value('due'),
              autoPostSkipped: const Value(false),
              deletedAt: const Value(null),
              updatedAt: Value(stamp),
              syncState: const Value(1),
            ),
          );
        } else {
          await _db
              .into(_db.loanInstallments)
              .insert(
                LoanInstallmentsCompanion.insert(
                  id: id,
                  createdAt: now,
                  updatedAt: GeneratedStamp.of(dueOn: r.dueOn, sourceUpdatedAt: row.updatedAt),
                  loanId: row.id,
                  seq: r.seq,
                  dueOn: r.dueOn,
                  principalMinor: 0,
                  interestMinor: interest,
                  insuranceMinor: Value(r.insuranceMinor),
                ),
              );
        }
        created++;
        createdHere++;
      }
      if (createdHere > 0) {
        _clock.observe(loanStamp);
        await _touchLoan(row.id, loanStamp);
      }
    }
    return created;
  });

  @override
  Future<int> postDueCardPlanInstallments({required String today}) async {
    final loanIds =
        await (_db.selectOnly(_db.loans)
              ..addColumns([_db.loans.id])
              ..where(
                _db.loans.deletedAt.isNull() &
                    _db.loans.status.equals(LoanStatus.active.name) &
                    _db.loans.cardAccountId.isNotNull(),
              ))
            .map((r) => r.read(_db.loans.id)!)
            .get();
    var posted = 0;
    for (final loanId in loanIds) {
      // In seq order: a row that cannot be posted holds back the later ones.
      while (true) {
        final done = await _postNextCardInstallment(loanId, today);
        if (done == _AutoPost.nothing) break;
        if (done == _AutoPost.posted) posted++;
      }
    }
    return posted;
  }

  /// Posts the oldest open installment of [loanId] when it is `due`, owed in
  /// full, not skipped by the user and due on or before [today]. The row is
  /// re-read inside the transaction, so two concurrent callers post it once.
  ///
  /// The payment's id comes from the installment. If it already exists (it
  /// arrived from another device) nothing is posted: a live one is counted on
  /// the installment, a deleted one means the user undid it. Only an edit of
  /// the plan made after that lets the next id of the series be posted (see
  /// [_releaseAutoPayments]).
  Future<_AutoPost> _postNextCardInstallment(String loanId, String today) async {
    try {
      return await _db.transaction<_AutoPost>(() async {
        final loan = await (_db.select(
          _db.loans,
        )..where((l) => l.id.equals(loanId) & l.deletedAt.isNull())).getSingleOrNull();
        if (loan == null || loan.status != LoanStatus.active.name || loan.cardAccountId == null) {
          return _AutoPost.nothing;
        }
        final inst = await _oldestOpen(loanId);
        if (inst == null ||
            inst.status != InstallmentStatus.due.name ||
            inst.paidMinor != 0 ||
            inst.autoPostSkipped ||
            inst.dueOn.compareTo(today) > 0) {
          return _AutoPost.nothing;
        }
        final series = await _autoPayments(inst.id);
        final known = series.where((p) => !_isReleased(p)).firstOrNull;
        if (known != null) {
          final applied = known.principalMinor + known.interestMinor + known.insuranceMinor;
          if (known.deletedAt != null || applied <= 0) return _AutoPost.nothing;
          final stamp = GeneratedStamp.after(inst.updatedAt);
          _clock.observe(stamp);
          await _updateInstallment(
            inst.id,
            stamp,
            paidMinor: applied,
            status: _statusFor(applied, _total(inst)),
          );
          await _syncPaidStatus(loanId, GeneratedStamp.after(loan.updatedAt));
          return _AutoPost.settled;
        }
        final result = await _payInstallment(
          loanId,
          parts: (
            feeMinor: 0,
            insuranceMinor: inst.insuranceMinor,
            interestMinor: inst.interestMinor,
            principalMinor: inst.principalMinor,
          ),
          paidOn: inst.dueOn,
          byUser: false,
          autoPaymentN: series.length,
        );
        return result is Ok<String> ? _AutoPost.posted : _AutoPost.nothing;
      });
    } on Object catch (e, st) {
      // One failing plan (e.g. a missing rate) must not stop the others.
      AppLogger.error('card plan auto-post failed', e, st);
      return _AutoPost.nothing;
    }
  }

  /// Automatic payments of [installmentId], deleted ones included, in series
  /// order.
  Future<List<LoanPaymentRow>> _autoPayments(String installmentId) async {
    final out = <LoanPaymentRow>[];
    while (true) {
      final id = DeterministicIds.installmentPayment(installmentId, out.length);
      final row = await (_db.select(
        _db.loanPayments,
      )..where((p) => p.id.equals(id))).getSingleOrNull();
      if (row == null) return out;
      out.add(row);
    }
  }

  /// Whether [p] no longer holds back the automatic posting of its
  /// installment: deleted, and without its transactions since
  /// [_releaseAutoPayments].
  static bool _isReleased(LoanPaymentRow p) =>
      p.deletedAt != null &&
      p.principalTxId == null &&
      p.interestTxId == null &&
      p.insuranceTxId == null &&
      p.feeTxId == null;

  /// Lets the app post [installmentId] again after the user edited the plan:
  /// its deleted automatic payments stop naming their (deleted) transactions.
  ///
  /// The mark is on the payment, with the stamp of the edit, so it travels
  /// with it: a device that only got the deletion, whatever its copy of the
  /// installment says, never posts over what the user undid.
  Future<void> _releaseAutoPayments(String installmentId, int now) async {
    for (final p in await _autoPayments(installmentId)) {
      if (p.deletedAt == null || _isReleased(p)) continue;
      await (_db.update(_db.loanPayments)..where((x) => x.id.equals(p.id))).write(
        LoanPaymentsCompanion(
          principalTxId: const Value(null),
          interestTxId: const Value(null),
          insuranceTxId: const Value(null),
          feeTxId: const Value(null),
          updatedAt: Value(now),
          syncState: const Value(1),
        ),
      );
    }
  }

  // ------------------------------------------------------ payment helpers

  /// Runs [body] in one DB transaction; a [_Rollback] thrown anywhere in it
  /// undoes every write and becomes an [Err].
  Future<Result<T>> _run<T>(String operation, Future<T> Function() body) =>
      guardStorage(operation, () async {
        try {
          return Ok(await _db.transaction<T>(body));
        } on _Rollback catch (e) {
          return Err(e.failure);
        }
      });

  Future<LoanRow> _activeLoanRow(String loanId) async {
    final row = await (_db.select(
      _db.loans,
    )..where((l) => l.id.equals(loanId) & l.deletedAt.isNull())).getSingleOrNull();
    if (row == null) throw const _Rollback(NotFoundFailure());
    if (row.status != LoanStatus.active.name) {
      throw const _Rollback(ValidationFailure({'status': 'El préstamo ya no está activo'}));
    }
    return row;
  }

  /// Validates what every payment needs before anything is written.
  Future<_PaymentContext> _paymentContext(
    String loanId,
    String paidOn,
    int? accountAmountMinor,
  ) async {
    final row = await _activeLoanRow(loanId);
    if (!_isDate(paidOn)) {
      throw const _Rollback(ValidationFailure({'paidOn': 'Fecha no válida'}));
    }
    // Back-dating is allowed (R29); only the loan's start bounds the date.
    if (paidOn.compareTo(row.startOn) < 0) {
      throw const _Rollback(
        ValidationFailure({'paidOn': 'La fecha no puede ser anterior al inicio del préstamo'}),
      );
    }
    final paymentId = row.paymentAccountId;
    final payment = paymentId == null
        ? null
        : await (_db.select(
            _db.accounts,
          )..where((a) => a.id.equals(paymentId) & a.deletedAt.isNull())).getSingleOrNull();
    if (payment == null) {
      throw const _Rollback(
        ValidationFailure({'paymentAccount': 'Elige la cuenta de pago del préstamo'}),
      );
    }
    final cross = payment.currencyCode != row.currencyCode;
    if (cross && (accountAmountMinor == null || accountAmountMinor <= 0)) {
      throw const _Rollback(
        ValidationFailure({'accountAmount': 'Indica cuánto salió o entró en la cuenta de pago'}),
      );
    }
    if (!cross && accountAmountMinor != null) {
      throw const _Rollback(
        ValidationFailure({'accountAmount': 'Solo cuando la cuenta usa otra moneda'}),
      );
    }
    final loan = await _loadLoan(loanId);
    if (loan == null) throw const _Rollback(NotFoundFailure());
    return _PaymentContext(row, loan, payment, await _baseCurrency());
  }

  static bool _isDate(String value) {
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) return false;
    return LocalDates.format(LocalDates.parse(value)) == value;
  }

  /// Each part >= 0 and the sum > 0. Returns the sum.
  static int _checkParts(SplitParts parts) {
    final total =
        parts.feeMinor + parts.insuranceMinor + parts.interestMinor + parts.principalMinor;
    if (parts.feeMinor < 0 ||
        parts.insuranceMinor < 0 ||
        parts.interestMinor < 0 ||
        parts.principalMinor < 0 ||
        total <= 0) {
      throw const _Rollback(_amountPositive);
    }
    return total;
  }

  Future<String> _baseCurrency() async =>
      (await _db.select(_db.userSettings).getSingle()).baseCurrency;

  /// Rate [currency] → [base] for a movement on an account of [currency]:
  /// none for the base currency, [given] for the payment account's
  /// currency when the user typed one, else the last known on/before [on].
  Future<int?> _rateFor(
    String currency,
    String base,
    String on,
    String? givenCurrency,
    int? given,
  ) async {
    if (currency == base) return null;
    if (given != null && currency == givenCurrency) return given;
    final rate = await _txs.rateOnOrBefore(currency, base, on);
    if (rate == null) throw const _Rollback(_missingRate);
    return rate.rateE8;
  }

  /// Rate `from → base` (× 1e8) implied by [fromMinor] of [from] being
  /// worth [toMinor] of [to], where `to → base` is [toRateE8] (1e8 when [to]
  /// is the base). BigInt, one half-even rounding (R24).
  static int _impliedRate(
    int fromMinor,
    Currency from,
    int toMinor,
    Currency to, {
    int toRateE8 = kFxOne,
    String field = 'accountAmount',
  }) {
    final rate = divRoundHalfEven(
      BigInt.from(toMinor) * BigInt.from(toRateE8) * pow10(from.exponent),
      BigInt.from(fromMinor) * pow10(to.exponent),
    );
    // Same bounds as a typed rate: an absurd pair of amounts is rejected
    // before any write (and BigInt.toInt() stays exact on Web).
    if (rate <= BigInt.zero || rate > BigInt.from(_maxRateE8)) {
      throw _Rollback(ValidationFailure({field: 'El monto en la cuenta no es razonable'}));
    }
    return rate.toInt();
  }

  static const _maxRateE8 = 1000000 * kFxOne;

  /// Writes the principal transfer and the interest / fee movements of a
  /// payment. [parts] are in the loan currency; the movements on the payment
  /// account use its currency (converted with the implicit rate).
  Future<_TxIds> _writePaymentTxs(
    _PaymentContext c,
    SplitParts parts,
    String paidOn,
    int? accountAmountMinor,
    int? fxRateE8,
    int now, {
    _Generated? generated,
  }) async {
    final row = c.row;
    final payable = row.direction == LoanDirection.payable.name;
    final cross = accountAmountMinor != null;
    final acct = cross
        ? PaymentSplit.toAccountCurrency(parts: parts, accountAmountMinor: accountAmountMinor)
        : parts;
    final payCurrency = c.payment.currencyCode;

    // Every rate is resolved before the first write.
    final int? payRate;
    final int? loanRate;
    final needLoanRate = !payable && parts.principalMinor > 0;
    if (cross) {
      // R24: the payment itself fixes the rate between its two sides.
      final loanTotal =
          parts.feeMinor + parts.insuranceMinor + parts.interestMinor + parts.principalMinor;
      final loanCurrency = Currency.of(row.currencyCode);
      final payCur = Currency.of(payCurrency);
      if (payCurrency == c.base) {
        payRate = null;
        loanRate = needLoanRate
            ? _impliedRate(loanTotal, loanCurrency, accountAmountMinor, payCur)
            : null;
      } else if (row.currencyCode == c.base) {
        payRate = _impliedRate(accountAmountMinor, payCur, loanTotal, loanCurrency);
        loanRate = null;
      } else {
        payRate = await _rateFor(payCurrency, c.base, paidOn, payCurrency, fxRateE8);
        loanRate = needLoanRate
            ? _impliedRate(loanTotal, loanCurrency, accountAmountMinor, payCur, toRateE8: payRate!)
            : null;
      }
    } else {
      payRate = await _rateFor(payCurrency, c.base, paidOn, payCurrency, fxRateE8);
      loanRate = needLoanRate
          ? await _rateFor(row.currencyCode, c.base, paidOn, payCurrency, fxRateE8)
          : null;
    }

    final day = LocalDates.parse(paidOn);
    final at = DateTime(day.year, day.month, day.day, 12);

    String? idOf(InstallmentPart part) => generated == null
        ? null
        : DeterministicIds.installmentPaymentTx(generated.installmentId, part, generated.n);

    String? principalId;
    if (parts.principalMinor > 0) {
      principalId = await _writeTx(
        generatedStamp: generated?.stamp,
        TransactionDraft(
          id: idOf(InstallmentPart.principal),
          kind: TransactionKind.transfer,
          accountId: payable ? c.payment.id : row.accountId,
          toAccountId: payable ? row.accountId : c.payment.id,
          amountMinor: payable ? acct.principalMinor : parts.principalMinor,
          toAmountMinor: cross ? (payable ? parts.principalMinor : acct.principalMinor) : null,
          fxRateE8: payable ? payRate : loanRate,
          occurredAt: at,
          description: row.name,
          loanId: row.id,
        ),
      );
    }

    String? categoryId;
    Future<String?> charge(int amountMinor, InstallmentPart part) async {
      if (amountMinor <= 0) return null;
      final kind = payable ? TransactionKind.expense : TransactionKind.income;
      categoryId ??= row.cardAccountId != null
          ? await CardChargesCategory.findOrCreate(_db, _ids, now)
          : await InterestCategory.findOrCreate(_db, _ids, kind.name, now);
      return _writeTx(
        generatedStamp: generated?.stamp,
        TransactionDraft(
          id: idOf(part),
          kind: kind,
          accountId: c.payment.id,
          amountMinor: amountMinor,
          fxRateE8: payRate,
          categoryId: categoryId,
          occurredAt: at,
          description: row.name,
          loanId: row.id,
        ),
      );
    }

    final interestId = await charge(acct.interestMinor, InstallmentPart.interest);
    // Insurance only exists on payable loans (an expense in "Seguros").
    String? insuranceId;
    if (acct.insuranceMinor > 0) {
      insuranceId = await _writeTx(
        generatedStamp: generated?.stamp,
        TransactionDraft(
          id: idOf(InstallmentPart.insurance),
          kind: TransactionKind.expense,
          accountId: c.payment.id,
          amountMinor: acct.insuranceMinor,
          fxRateE8: payRate,
          categoryId: await InsuranceCategory.findOrCreate(_db, _ids, now),
          occurredAt: at,
          description: row.name,
          loanId: row.id,
        ),
      );
    }
    final feeId = await charge(acct.feeMinor, InstallmentPart.fee);
    return (principal: principalId, interest: interestId, insurance: insuranceId, fee: feeId);
  }

  Future<String> _insertPayment(
    String loanId,
    LoanPaymentKind kind,
    String paidOn,
    SplitParts parts,
    _TxIds txIds,
    int now, {
    String? installmentId,
    _Generated? generated,
    int? loanStamp,
  }) async {
    final id = generated == null
        ? _ids.next()
        : DeterministicIds.installmentPayment(generated.installmentId, generated.n);
    await _db
        .into(_db.loanPayments)
        .insert(
          LoanPaymentsCompanion.insert(
            id: id,
            createdAt: now,
            updatedAt: generated?.stamp ?? now,
            loanId: loanId,
            installmentId: Value(installmentId),
            paidOn: paidOn,
            principalTxId: Value(txIds.principal),
            interestTxId: Value(txIds.interest),
            feeTxId: Value(txIds.fee),
            insuranceTxId: Value(txIds.insurance),
            kind: kind.name,
            principalMinor: Value(parts.principalMinor),
            interestMinor: Value(parts.interestMinor),
            feeMinor: Value(parts.feeMinor),
            insuranceMinor: Value(parts.insuranceMinor),
          ),
        );
    await _touchLoan(loanId, loanStamp ?? now);
    return id;
  }

  /// Marks the loan row changed: a backup merge picks a whole loan by its
  /// row's `updatedAt` (R30), so every payment or undo must move it.
  Future<void> _touchLoan(String loanId, int now) =>
      (_db.update(_db.loans)..where((l) => l.id.equals(loanId))).write(
        LoansCompanion(updatedAt: Value(now), syncState: const Value(1)),
      );

  /// Most recently recorded payment that can be reverted (R29): by creation
  /// instant, then by installment, then id, whatever its paid date (ids of
  /// automatic payments carry no time). Payments apply to the oldest open
  /// installment in recording order, so undoing them in reverse recording
  /// order is exact.
  Future<LoanPaymentRow?> _lastPayment(String loanId) async {
    final p = _db.loanPayments;
    final i = _db.loanInstallments;
    final row =
        await (_revertible(loanId).join([leftOuterJoin(i, i.id.equalsExp(p.installmentId))])
              ..orderBy([
                OrderingTerm.desc(p.createdAt),
                OrderingTerm.desc(i.seq),
                OrderingTerm.desc(p.id),
              ])
              ..limit(1))
            .getSingleOrNull();
    return row?.readTable(p);
  }

  /// Latest paid date among the revertible payments, if any.
  Future<String?> _latestPaidOn(String loanId) async =>
      (await (_revertible(loanId)
                ..orderBy([(p) => OrderingTerm.desc(p.paidOn)])
                ..limit(1))
              .getSingleOrNull())
          ?.paidOn;

  SimpleSelectStatement<$LoanPaymentsTable, LoanPaymentRow> _revertible(String loanId) =>
      _db.select(_db.loanPayments)..where(
        (p) =>
            p.loanId.equals(loanId) &
            p.deletedAt.isNull() &
            p.kind.isIn(const ['installment', 'extra', 'writeOff']),
      );

  Future<List<LoanInstallmentRow>> _openRows(String loanId) =>
      (_db.select(_db.loanInstallments)
            ..where(
              (i) =>
                  i.loanId.equals(loanId) &
                  i.deletedAt.isNull() &
                  i.status.isIn(const ['due', 'partial']),
            )
            ..orderBy([(i) => OrderingTerm.asc(i.seq)]))
          .get();

  Future<LoanInstallmentRow?> _oldestOpen(String loanId) async {
    final rows = await _openRows(loanId);
    return rows.isEmpty ? null : rows.first;
  }

  static int _total(LoanInstallmentRow i) =>
      i.principalMinor + i.interestMinor + i.insuranceMinor + i.feeMinor;

  @override
  Stream<Map<String, int>> watchChargedLateFees(String loanId) =>
      _recordedQuery(loanId).watch().map((rows) {
        final out = <String, int>{};
        for (final r in rows) {
          if (r.feeMinor > 0) out[r.installmentId!] = (out[r.installmentId!] ?? 0) + r.feeMinor;
        }
        return out;
      });

  @override
  Stream<Map<String, SplitParts>> watchRecordedParts([String? loanId]) =>
      _recordedQuery(loanId).watch().map(_sumParts);

  SimpleSelectStatement<$LoanPaymentsTable, LoanPaymentRow> _recordedQuery(String? loanId) =>
      _db.select(_db.loanPayments)..where(
        (p) =>
            (loanId == null ? const Constant(true) : p.loanId.equals(loanId)) &
            p.deletedAt.isNull() &
            p.kind.equals(LoanPaymentKind.installment.name) &
            p.installmentId.isNotNull(),
      );

  /// Σ parts of the live `installment`-kind payments, by installment id
  /// (R25: the payment rows say what each part received).
  Future<Map<String, SplitParts>> _recordedParts(String loanId) async =>
      _sumParts(await _recordedQuery(loanId).get());

  static Map<String, SplitParts> _sumParts(List<LoanPaymentRow> rows) {
    final out = <String, SplitParts>{};
    for (final r in rows) {
      final prev =
          out[r.installmentId!] ??
          (feeMinor: 0, insuranceMinor: 0, interestMinor: 0, principalMinor: 0);
      out[r.installmentId!] = (
        feeMinor: prev.feeMinor + r.feeMinor,
        insuranceMinor: prev.insuranceMinor + r.insuranceMinor,
        interestMinor: prev.interestMinor + r.interestMinor,
        principalMinor: prev.principalMinor + r.principalMinor,
      );
    }
    return out;
  }

  /// Paid per part of [i]: its payment rows, plus the fee → interest →
  /// principal waterfall for `paidMinor` they do not explain (rows paid at
  /// creation have no payment rows).
  SplitParts _paidParts(LoanInstallmentRow i, Map<String, SplitParts> recorded) =>
      PaymentSplit.paid(_mapInstallment(i), recorded: recorded[i.id]);

  /// Principal already covered on [i] (see [_paidParts]).
  int _paidPrincipal(LoanInstallmentRow i, Map<String, SplitParts> recorded) {
    final p = _paidParts(i, recorded).principalMinor;
    return p > i.principalMinor ? i.principalMinor : p;
  }

  static InstallmentStatus _statusFor(int paidMinor, int totalMinor) {
    if (paidMinor <= 0) return InstallmentStatus.due;
    return paidMinor >= totalMinor ? InstallmentStatus.paid : InstallmentStatus.partial;
  }

  static PlannedInstallment _planned(LoanInstallmentRow i) => PlannedInstallment(
    seq: i.seq,
    dueOn: i.dueOn,
    principalMinor: i.principalMinor,
    interestMinor: i.interestMinor,
  );

  Future<void> _updateInstallment(
    String id,
    int now, {
    int? principalMinor,
    int? interestMinor,
    int? insuranceMinor,
    int? paidMinor,
    bool? autoPostSkipped,
    required InstallmentStatus status,
  }) => (_db.update(_db.loanInstallments)..where((i) => i.id.equals(id))).write(
    LoanInstallmentsCompanion(
      autoPostSkipped: autoPostSkipped == null ? const Value.absent() : Value(autoPostSkipped),
      principalMinor: principalMinor == null ? const Value.absent() : Value(principalMinor),
      interestMinor: interestMinor == null ? const Value.absent() : Value(interestMinor),
      insuranceMinor: insuranceMinor == null ? const Value.absent() : Value(insuranceMinor),
      paidMinor: paidMinor == null ? const Value.absent() : Value(paidMinor),
      status: Value(status.name),
      updatedAt: Value(now),
      syncState: const Value(1),
    ),
  );

  /// Recomputes the open installments after an extra payment left
  /// [remaining] principal. Every row it changes gets `updatedAt = now`
  /// (the payment row's `createdAt`), which is how [_revertExtra] finds them.
  ///
  /// A partial installment keeps its values; only the `due` ones are
  /// replanned (rows updated in place, dropped ones marked `skipped` with
  /// their values untouched — a seq is never re-inserted).
  Future<void> _replanAfterExtra(
    LoanRow loan,
    int remaining,
    ExtraPaymentMode mode,
    int now,
  ) async {
    await _replanOpenRows(loan, remaining, mode, now);
    await _closeSettledRows(loan.id, now);
  }

  /// Open rows that owe nothing on any part after a replan (e.g. 0-principal
  /// rows of a tiny remainder) become `paid`, so the next payment goes to a
  /// row that owes something. `updatedAt = now` lets [_revertExtra] reopen
  /// them.
  Future<void> _closeSettledRows(String loanId, int now) async {
    final recorded = await _recordedParts(loanId);
    for (final r in await _openRows(loanId)) {
      final left = PaymentSplit.remaining(_mapInstallment(r), paid: _paidParts(r, recorded));
      if (left.insuranceMinor + left.interestMinor + left.principalMinor == 0) {
        await _updateInstallment(r.id, now, status: InstallmentStatus.paid);
      }
    }
  }

  Future<void> _replanOpenRows(LoanRow loan, int remaining, ExtraPaymentMode mode, int now) async {
    final rows = await _openRows(loan.id);
    final partials = [
      for (final r in rows)
        if (r.status == InstallmentStatus.partial.name) r,
    ];
    final dues = [
      for (final r in rows)
        if (r.status == InstallmentStatus.due.name) r,
    ];
    final recorded = await _recordedParts(loan.id);
    final unpaid = partials.fold<int>(
      0,
      (a, r) => a + r.principalMinor - _paidPrincipal(r, recorded),
    );
    final target = remaining - unpaid;

    if (target <= 0) {
      for (final d in dues) {
        await _updateInstallment(d.id, now, status: InstallmentStatus.skipped);
      }
      if (remaining <= 0) {
        // Loan paid off: a partial installment is closed as it is.
        for (final p in partials) {
          await _updateInstallment(p.id, now, status: InstallmentStatus.paid);
        }
        return;
      }
      // The extra also covered part of the partial installments' principal
      // (latest first). Flat keeps its interest: the dropped installments'
      // interest moves onto the last partial one. Only a row's principal
      // shrinks, by at most what is still owed of it, so its recorded parts
      // (R25) never exceed any part and its paid principal is unchanged.
      var cut = -target;
      final flat = loan.interestMethod == InterestMethod.flat.name;
      var dropped = flat ? dues.fold<int>(0, (a, d) => a + d.interestMinor) : 0;
      for (final p in partials.reversed) {
        final left = p.principalMinor - _paidPrincipal(p, recorded);
        final take = cut < left ? cut : left;
        cut -= take;
        if (take == 0 && dropped == 0) continue;
        await _updateInstallment(
          p.id,
          now,
          principalMinor: p.principalMinor - take,
          interestMinor: p.interestMinor + dropped,
          status: InstallmentStatus.partial,
        );
        dropped = 0;
      }
      return;
    }
    if (dues.isEmpty) return;

    final changes = await _terms.rateChanges(loan.id);
    final planned = Amortization.replan(
      open: [for (final d in dues) _planned(d)],
      remainingPrincipalMinor: target,
      // The rate in force (after any rate change), as ExtraPaymentSavings.
      rateBp: LoanScheduleChanges.rateFor(dues.first.dueOn, loan.interestRateBp, changes),
      method: InterestMethod.values.byName(loan.interestMethod),
      frequency: LoanFrequency.values.byName(loan.frequency),
      intervalDays: loan.intervalDays,
      mode: mode,
    );
    final bySeq = {for (final p in planned) p.seq: p};
    for (final d in dues) {
      final p = bySeq[d.seq];
      if (p == null) {
        await _updateInstallment(d.id, now, status: InstallmentStatus.skipped);
      } else {
        await _updateInstallment(
          d.id,
          now,
          principalMinor: p.principalMinor,
          interestMinor: p.interestMinor,
          status: InstallmentStatus.due,
        );
      }
    }
    await _reapplyLaterRates(loan, dues.first.dueOn, changes, now);
  }

  /// A replan or rebuild prices every open row at the rate in force on the
  /// first one ([firstDueOn]); the live rate changes dated inside the open
  /// rows are then re-applied in date order, exactly as [changeRate] applied
  /// them. French only: flat keeps the interest stored on its rows.
  Future<void> _reapplyLaterRates(
    LoanRow loan,
    String firstDueOn,
    List<LoanRateChange> changes,
    int now,
  ) async {
    if (loan.interestMethod != InterestMethod.french.name) return;
    for (final c in LoanScheduleChanges.laterThan(firstDueOn, changes)) {
      await _repriceAfterRate(loan, c.effectiveOn, c.rateBp, now);
    }
  }

  /// Undoes [_replanAfterExtra] for the extra payment created at
  /// [createdAt] that paid [extraPrincipalMinor], after its transfer was
  /// already soft-deleted.
  ///
  /// Rows it touched (`updatedAt == createdAt`) are reopened: `skipped` →
  /// `due`, a partial closed by the payoff (`paid` with paidMinor < total) →
  /// `partial`. Then the open rows are rebuilt so their principal adds up to
  /// the restored remaining principal exactly. There is no snapshot of the
  /// schedule before the extra: totals are exact, but a row may differ by
  /// rounding from its value before the extra.
  Future<void> _revertExtra(LoanRow loan, int createdAt, int extraPrincipalMinor, int now) async {
    final rows =
        await (_db.select(_db.loanInstallments)
              ..where((i) => i.loanId.equals(loan.id) & i.deletedAt.isNull())
              ..orderBy([(i) => OrderingTerm.asc(i.seq)]))
            .get();
    final recorded = await _recordedParts(loan.id);
    final rebuildSet = <LoanInstallmentRow>[];
    var fixedUnpaid = 0;
    var interestOutside = 0;
    var interestNotSkipped = 0;
    var interestTouchedSkipped = 0;
    for (final r in rows) {
      final touched = r.updatedAt == createdAt;
      final status = InstallmentStatus.values.byName(r.status);
      if (status == InstallmentStatus.skipped) {
        if (touched) interestTouchedSkipped += r.interestMinor;
      } else {
        interestNotSkipped += r.interestMinor;
      }
      // Rows the extra closed: dropped (`skipped`), a partial closed by the
      // payoff, or a row left owing nothing (`paid`, see _closeSettledRows).
      final reopened =
          touched && (status == InstallmentStatus.skipped || status == InstallmentStatus.paid);
      if (status == InstallmentStatus.due ||
          reopened ||
          (touched && status == InstallmentStatus.partial)) {
        rebuildSet.add(r);
      } else if (status == InstallmentStatus.partial) {
        fixedUnpaid += r.principalMinor - _paidPrincipal(r, recorded);
        interestOutside += r.interestMinor;
      } else if (status == InstallmentStatus.paid) {
        interestOutside += r.interestMinor;
      }
    }
    if (rebuildSet.isEmpty) return;

    final remaining = (await _loadLoan(loan.id))?.remainingPrincipalMinor ?? 0;
    final paidInSet = rebuildSet.fold<int>(0, (a, r) => a + _paidPrincipal(r, recorded));
    final principal = remaining - fixedUnpaid + paidInSet;

    final method = InterestMethod.values.byName(loan.interestMethod);
    final frequency = LoanFrequency.values.byName(loan.frequency);
    var interest = 0;
    if (method == InterestMethod.flat) {
      // Flat interest is fixed: a replan moves what the dropped rows carried
      // onto the kept ones, so the rows not skipped still hold the interest
      // they held before the extra — except after a payoff, which drops it.
      // Taken from the rows (they carry any rate change), minus what the
      // rows outside the rebuild carry.
      final paidOff = remaining - extraPrincipalMinor <= 0;
      final before = interestNotSkipped + (paidOff ? interestTouchedSkipped : 0);
      interest = before - interestOutside;
    }
    final changes = await _terms.rateChanges(loan.id);
    final planned = Amortization.rebuild(
      open: [for (final r in rebuildSet) _planned(r)],
      principalMinor: principal,
      interestMinor: interest,
      rateBp: LoanScheduleChanges.rateFor(rebuildSet.first.dueOn, loan.interestRateBp, changes),
      method: method,
      frequency: frequency,
      intervalDays: loan.intervalDays,
    );
    final bySeq = {for (final p in planned) p.seq: p};
    // Each flat row gets its own interest back (it may differ from row to row
    // after a rate change), plus its part of what an earlier extra moved.
    final own = _flatInterest(loan, changes);
    final flatInterests = own == null
        ? null
        : Amortization.spreadOver([
            for (final r in rebuildSet) own[r.seq] ?? r.interestMinor,
          ], interest);
    // Never below what a row already received per part (R25): the excess
    // comes from the other rebuilt rows, so the sums stay exact.
    final paid = [for (final r in rebuildSet) _paidParts(r, recorded)];
    final principals = Amortization.raiseToFloors(
      [for (final r in rebuildSet) bySeq[r.seq]?.principalMinor ?? r.principalMinor],
      [for (final p in paid) p.principalMinor],
    );
    final interests = Amortization.raiseToFloors(
      flatInterests ?? [for (final r in rebuildSet) bySeq[r.seq]?.interestMinor ?? r.interestMinor],
      [for (final p in paid) p.interestMinor],
    );
    for (var n = 0; n < rebuildSet.length; n++) {
      final r = rebuildSet[n];
      final principalMinor = principals[n];
      final interestMinor = interests[n];
      await _updateInstallment(
        r.id,
        now,
        principalMinor: principalMinor,
        interestMinor: interestMinor,
        status: _statusFor(
          r.paidMinor,
          principalMinor + interestMinor + r.insuranceMinor + r.feeMinor,
        ),
      );
    }
    await _reapplyLaterRates(loan, rebuildSet.first.dueOn, changes, now);
  }

  /// Interest-only rows with nothing paid owe the interest of the principal
  /// that is left now: recomputed after any change of that principal (extra
  /// payment, unscheduled payment or an undo). With nothing left they are
  /// `skipped` (values untouched); `skipped` rows come back as `due` when
  /// principal is owed again.
  ///
  /// With [after] (the principal movement's date) only rows due after it
  /// are repriced: rédito already overdue was owed on the old principal.
  Future<void> _recalcInterestOnly(String loanId, int now, {String? after}) async {
    final loan = await _loadLoan(loanId);
    if (loan == null) return;
    final remaining = loan.remainingPrincipalMinor;
    final skipped =
        await (_db.select(_db.loanInstallments)..where(
              (i) =>
                  i.loanId.equals(loanId) &
                  i.deletedAt.isNull() &
                  i.status.equals(InstallmentStatus.skipped.name) &
                  i.paidMinor.equals(0),
            ))
            .get();
    if (remaining > 0) {
      for (final r in skipped) {
        await _updateInstallment(r.id, now, status: InstallmentStatus.due);
      }
    }
    final rows =
        await (_db.select(_db.loanInstallments)
              ..where((i) => i.loanId.equals(loanId) & i.deletedAt.isNull())
              ..orderBy([(i) => OrderingTerm.asc(i.seq)]))
            .get();
    if (remaining <= 0) {
      for (final r in rows) {
        if (r.status == InstallmentStatus.due.name && r.paidMinor == 0) {
          await _updateInstallment(r.id, now, status: InstallmentStatus.skipped);
        }
      }
      return;
    }
    // Each row owes the interest at the rate in force on its date.
    final changes = await _terms.rateChanges(loanId);
    for (final r in rows) {
      if (r.status != InstallmentStatus.due.name || r.paidMinor != 0) continue;
      if (after != null && r.dueOn.compareTo(after) <= 0) continue;
      final interest = Amortization.periodInterest(
        balanceMinor: remaining,
        rateBp: LoanScheduleChanges.rateFor(r.dueOn, loan.interestRateBp, changes),
        frequency: loan.frequency,
        intervalDays: loan.intervalDays,
      );
      if (r.interestMinor != interest) {
        await _updateInstallment(r.id, now, interestMinor: interest, status: InstallmentStatus.due);
      }
    }
  }

  Future<void> _setLoanStatus(String loanId, LoanStatus status, int now) =>
      (_db.update(_db.loans)..where((l) => l.id.equals(loanId))).write(
        LoansCompanion(
          status: Value(status.name),
          updatedAt: Value(now),
          syncState: const Value(1),
        ),
      );

  /// `paid` once no principal is left, `active` again if some is (after a
  /// reverted payment). A written-off loan is left alone.
  Future<void> _syncPaidStatus(String loanId, int now) async {
    final loan = await _loadLoan(loanId);
    if (loan == null || loan.status == LoanStatus.writtenOff) return;
    final wanted = loan.remainingPrincipalMinor <= 0 ? LoanStatus.paid : LoanStatus.active;
    if (wanted != loan.status) await _setLoanStatus(loanId, wanted, now);
  }

  // -------------------------------------------------------------- helpers

  /// Validates [input] and gathers what the write needs. Must run inside the
  /// caller's DB transaction.
  Future<Result<_Prepared>> _prepare(LoanDraft input) async {
    final kind = input.cardPlanKind;
    final d = input.copyWith(
      name: input.name.trim(),
      counterpartyName: _blankToNull(input.counterpartyName),
      notes: _blankToNull(input.notes),
      // An installment purchase never has a disbursement; an extra
      // financing has one unless the money was received before the app.
      recordDisbursement: kind != CardPlanKind.installmentPurchase && input.recordDisbursement,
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
    final errors = LoanValidator.validate(
      d,
      accounts: facts,
      creditCardIds: {
        for (final a in rows)
          if (a.type == 'creditCard') a.id,
      },
    );
    if (errors.isNotEmpty) return Err(ValidationFailure(errors));
    final categoryId = d.purchaseCategoryId;
    if (categoryId != null) {
      final category =
          await (_db.select(_db.categories)..where(
                (c) => c.id.equals(categoryId) & c.deletedAt.isNull() & c.kind.equals('expense'),
              ))
              .getSingleOrNull();
      if (category == null) return const Err(_missingCategory);
    }
    final guaranteeFailure = LoanTermsWriter.checkGuarantees(d.guarantees, {
      for (final a in rows) a.id: a.type,
    });
    if (guaranteeFailure != null) return Err(guaranteeFailure);

    final term = d.termCount;
    final firstDueOn =
        d.firstDueOn ?? Amortization.firstDueOnDefault(d.frequency, d.intervalDays, d.startOn);
    final plan = term == null
        ? (d.interestMethod == InterestMethod.interestOnly
              ? LoanTermsWriter.interestOnlyUpToHorizon(
                  remainingPrincipalMinor: d.principalMinor,
                  rateBp: d.interestRateBp,
                  frequency: d.frequency,
                  intervalDays: d.intervalDays,
                  firstDueOn: firstDueOn,
                  startSeq: 1,
                  today: _clock.now(),
                )
              : const <PlannedInstallment>[])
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
    AccountRow? row(String? id) => id == null ? null : rows.firstWhere((a) => a.id == id);
    final payment = row(d.paymentAccountId);
    final disbursement = row(d.disbursementAccountId) ?? payment;
    return Ok(_Prepared(d, plan, remaining, payment, disbursement));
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
    final payment = p.disbursement;
    if (!d.recordDisbursement || payment == null) return const Ok(null);

    final payable = d.direction == LoanDirection.payable;
    final crossCurrency = payment.currencyCode != d.currencyCode;
    final accountAmount = crossCurrency ? d.disbursementAccountAmountMinor! : d.principalMinor;
    final sourceCurrency = payable ? d.currencyCode : payment.currencyCode;

    int? rateE8;
    final base = (await _db.select(_db.userSettings).getSingle()).baseCurrency;
    final loanCurrency = Currency.of(d.currencyCode);
    final payCurrency = Currency.of(payment.currencyCode);
    if (sourceCurrency == base) {
      rateE8 = null;
    } else if (crossCurrency && payable && payment.currencyCode == base) {
      // R24: loan → base rate implied by the disbursement itself.
      rateE8 = _impliedRate(
        d.principalMinor,
        loanCurrency,
        accountAmount,
        payCurrency,
        field: 'disbursementAmount',
      );
    } else if (crossCurrency && !payable && d.currencyCode == base) {
      rateE8 = _impliedRate(
        accountAmount,
        payCurrency,
        d.principalMinor,
        loanCurrency,
        field: 'disbursementAmount',
      );
    } else {
      // Same currency, or neither side in the base: the account's stored
      // rate; a payable loan's side is that rate × the implied rate.
      final rate = await _txs.rateOnOrBefore(payment.currencyCode, base, d.startOn);
      if (rate == null) return const Err(_missingRate);
      rateE8 = payable && crossCurrency
          ? _impliedRate(
              d.principalMinor,
              loanCurrency,
              accountAmount,
              payCurrency,
              toRateE8: rate.rateE8,
              field: 'disbursementAmount',
            )
          : rate.rateE8;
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

  Future<String> _writeTx(TransactionDraft draft, {int? generatedStamp}) async {
    final saved = await _txs.writeInCurrentTransaction(draft, generatedStamp: generatedStamp);
    return switch (saved) {
      Ok(:final value) => value,
      Err(:final failure) => throw _Rollback(failure),
    };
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
    // An installment purchase's debt comes from its purchase expense: the
    // opening balance only holds what was already paid before the app.
    final opening = d.cardPlanKind == CardPlanKind.installmentPurchase
        ? d.principalMinor - p.remaining
        : carriesOpeningBalance
        ? (payable ? -p.remaining : p.remaining)
        : 0;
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
        rateEntry: Value(d.rateEntry.name),
        closingCostMinor: Value(d.closingCostMinor),
        lateFeeKind: Value(d.lateFeeKind.name),
        lateFeeBp: Value(d.lateFeeBp),
        lateFeeMinor: Value(d.lateFeeMinor),
        lateGraceDays: Value(d.lateGraceDays),
        prepayPenaltyBp: Value(d.prepayPenaltyBp),
        prepayPenaltyMonths: Value(d.prepayPenaltyMonths),
        collateralKind: Value(d.collateralKind.name),
        collateralNote: Value(d.collateralNote),
        cardAccountId: Value(d.cardAccountId),
        cardPlanKind: Value(d.cardPlanKind?.name),
        disbursementAccountId: Value(d.disbursementAccountId),
      );

  /// Writes the schedule rows with ids derived from `(loanId, seq)`, so two
  /// devices that build the same schedule produce the same rows.
  ///
  /// With [regenerate] the loan already has rows: a `seq` that is still in
  /// the plan is rewritten in place (same id, revived if it was tombstoned),
  /// a `seq` that left the plan is tombstoned and a new `seq` is inserted.
  /// Rows are never physically deleted.
  Future<void> _insertInstallments(
    String loanId,
    _Prepared p,
    List<LoanInsurance> insurances,
    int now, {
    bool regenerate = false,
  }) async {
    final existing = regenerate
        ? {
            for (final r in await (_db.select(
              _db.loanInstallments,
            )..where((i) => i.loanId.equals(loanId))).get())
              r.seq: r,
          }
        : const <int, LoanInstallmentRow>{};
    final planned = <int>{};
    for (final row in LoanTermsWriter.withInsurance(p.plan, insurances)) {
      planned.add(row.seq);
      final id = DeterministicIds.installment(loanId, row.seq);
      final paid = row.seq <= p.draft.alreadyPaidCount;
      final paidMinor = paid ? row.principalMinor + row.interestMinor + row.insuranceMinor : 0;
      final status = paid ? 'paid' : 'due';
      if (existing.containsKey(row.seq)) {
        await (_db.update(_db.loanInstallments)..where((i) => i.id.equals(id))).write(
          LoanInstallmentsCompanion(
            dueOn: Value(row.dueOn),
            principalMinor: Value(row.principalMinor),
            interestMinor: Value(row.interestMinor),
            feeMinor: const Value(0),
            insuranceMinor: Value(row.insuranceMinor),
            paidMinor: Value(paidMinor),
            status: Value(status),
            autoPostSkipped: const Value(false),
            deletedAt: const Value(null),
            updatedAt: Value(now),
            syncState: const Value(1),
          ),
        );
        if (p.draft.cardAccountId != null) await _releaseAutoPayments(id, now);
        continue;
      }
      await _db
          .into(_db.loanInstallments)
          .insert(
            LoanInstallmentsCompanion.insert(
              id: id,
              createdAt: now,
              updatedAt: now,
              loanId: loanId,
              seq: row.seq,
              dueOn: row.dueOn,
              principalMinor: row.principalMinor,
              interestMinor: row.interestMinor,
              insuranceMinor: Value(row.insuranceMinor),
              paidMinor: Value(paidMinor),
              status: Value(status),
            ),
          );
    }
    for (final r in existing.values) {
      if (planned.contains(r.seq) || r.deletedAt != null) continue;
      await (_db.update(_db.loanInstallments)..where((i) => i.id.equals(r.id))).write(
        LoanInstallmentsCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
          syncState: const Value(1),
        ),
      );
    }
  }

  /// One-off closing cost: an expense on the payment account dated at the
  /// start, plus the `closingCost` payment that points at it.
  Future<void> _writeClosingCost(String loanId, _Prepared p, int now) async {
    final d = p.draft;
    final payment = p.payment;
    if (d.closingCostMinor <= 0 || payment == null) return;
    final base = await _baseCurrency();
    final rate = await _rateFor(payment.currencyCode, base, d.startOn, null, null);
    final categoryId = await InterestCategory.findOrCreate(
      _db,
      _ids,
      TransactionKind.expense.name,
      now,
    );
    final day = LocalDates.parse(d.startOn);
    final txId = await _writeTx(
      TransactionDraft(
        kind: TransactionKind.expense,
        accountId: payment.id,
        amountMinor: d.closingCostMinor,
        fxRateE8: rate,
        categoryId: categoryId,
        occurredAt: DateTime(day.year, day.month, day.day, 12),
        description: d.name,
        loanId: loanId,
      ),
    );
    await _insertPayment(
      loanId,
      LoanPaymentKind.closingCost,
      d.startOn,
      (feeMinor: d.closingCostMinor, insuranceMinor: 0, interestMinor: 0, principalMinor: 0),
      (principal: null, interest: null, insurance: null, fee: txId),
      now,
    );
  }

  bool _insurancesChanged(List<LoanInsurance> stored, List<LoanInsuranceDraft> drafts) {
    String key(InsuranceKind k, String? label, int amount, String on, String? end) =>
        '${k.name}|${label?.trim() ?? ''}|$amount|$on|${end ?? ''}';
    final a = [for (final i in stored) key(i.kind, i.label, i.amountMinor, i.effectiveOn, i.endsOn)]
      ..sort();
    final b = [for (final i in drafts) key(i.kind, i.label, i.amountMinor, i.effectiveOn, i.endsOn)]
      ..sort();
    if (a.length != b.length) return true;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return true;
    }
    return false;
  }

  bool _guaranteesChanged(List<LoanGuarantee> stored, List<LoanGuaranteeDraft> drafts) {
    final a = {for (final g in stored) g.accountId: g.amountMinor};
    final b = {for (final g in drafts) g.accountId: g.amountMinor};
    if (a.length != b.length) return true;
    return a.entries.any((e) => b[e.key] != e.value);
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

  /// The live disbursement transfer: a loan transfer no payment points at.
  Future<TransactionRow?> _disbursementTx(String loanId) async {
    final linked = <String>{};
    final payments = await (_db.select(
      _db.loanPayments,
    )..where((p) => p.loanId.equals(loanId))).get();
    for (final p in payments) {
      for (final txId in [p.principalTxId, p.interestTxId, p.feeTxId]) {
        if (txId != null) linked.add(txId);
      }
    }
    final rows =
        await (_db.select(_db.transactions)
              ..where(
                (t) => t.loanId.equals(loanId) & t.deletedAt.isNull() & t.kind.equals('transfer'),
              )
              ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
            .get();
    for (final row in rows) {
      if (!linked.contains(row.id)) return row;
    }
    return null;
  }

  /// How the draft's disbursement differs from the stored transfer.
  _DisbursementChange _disbursementChange(LoanRow e, _Prepared p, TransactionRow? stored) {
    final d = p.draft;
    final payment = p.disbursement;
    final wanted = d.recordDisbursement && payment != null;
    if (stored == null) return wanted ? _DisbursementChange.other : _DisbursementChange.none;
    final payable = e.direction == LoanDirection.payable.name;
    final storedAccount = payable ? stored.toAccountId : stored.accountId;
    if (storedAccount != (d.disbursementAccountId ?? d.paymentAccountId)) {
      return _DisbursementChange.account;
    }
    if (!wanted) return _DisbursementChange.other;
    final storedAmount = payable
        ? (stored.toAmountMinor ?? stored.amountMinor)
        : stored.amountMinor;
    final wantedAmount = payment.currencyCode != d.currencyCode
        ? d.disbursementAccountAmountMinor
        : d.principalMinor;
    return storedAmount == wantedAmount ? _DisbursementChange.none : _DisbursementChange.other;
  }

  /// The live purchase expense of an installment purchase: a loan expense
  /// no payment points at.
  Future<TransactionRow?> _purchaseTx(String loanId) async {
    final linked = <String>{};
    final payments = await (_db.select(
      _db.loanPayments,
    )..where((p) => p.loanId.equals(loanId))).get();
    for (final p in payments) {
      for (final txId in [p.interestTxId, p.feeTxId, p.insuranceTxId]) {
        if (txId != null) linked.add(txId);
      }
    }
    final rows =
        await (_db.select(_db.transactions)
              ..where(
                (t) => t.loanId.equals(loanId) & t.deletedAt.isNull() & t.kind.equals('expense'),
              )
              ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
            .get();
    for (final row in rows) {
      if (!linked.contains(row.id)) return row;
    }
    return null;
  }

  /// Writes (or updates in place) the single purchase expense of an
  /// installment purchase: the whole principal from the hidden account on
  /// `startOn`, in the chosen category. Unchanged rows are left alone.
  Future<void> _syncPurchase(
    String loanId,
    String loanAccountId,
    _Prepared p,
    TransactionRow? stored,
  ) async {
    final d = p.draft;
    if (d.cardPlanKind != CardPlanKind.installmentPurchase) return;
    if (stored != null &&
        stored.amountMinor == d.principalMinor &&
        stored.occurredOn == d.startOn &&
        stored.categoryId == d.purchaseCategoryId &&
        stored.description == d.name &&
        stored.accountId == loanAccountId) {
      return;
    }
    final base = await _baseCurrency();
    // An edit that leaves amount, date and currency alone keeps the stored
    // rate: a rate added later must not rewrite the purchase's history.
    final sameMoney =
        stored != null &&
        stored.amountMinor == d.principalMinor &&
        stored.occurredOn == d.startOn &&
        stored.currencyCode == d.currencyCode;
    final rate = sameMoney
        ? (d.currencyCode == base ? null : stored.fxRateE8)
        : await _rateFor(d.currencyCode, base, d.startOn, null, null);
    final day = LocalDates.parse(d.startOn);
    await _writeTx(
      TransactionDraft(
        id: stored?.id,
        kind: TransactionKind.expense,
        accountId: loanAccountId,
        amountMinor: d.principalMinor,
        fxRateE8: rate,
        categoryId: d.purchaseCategoryId,
        occurredAt: DateTime(day.year, day.month, day.day, 12),
        description: d.name,
        loanId: loanId,
      ),
    );
  }

  static String? _blankToNull(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}

enum _DisbursementChange {
  none,

  /// Only the payment account differs.
  account,

  /// Toggled on/off or a different amount.
  other,
}

class _Prepared {
  const _Prepared(this.draft, this.plan, this.remaining, this.payment, this.disbursement);

  /// Trimmed draft.
  final LoanDraft draft;
  final List<PlannedInstallment> plan;

  /// Principal still owed at [LoanDraft.startOn] (after already-paid ones).
  final int remaining;
  final AccountRow? payment;

  /// Account that receives the disbursement: its own one, else [payment].
  final AccountRow? disbursement;
}

class _PaymentContext {
  const _PaymentContext(this.row, this.loan, this.payment, this.base);

  final LoanRow row;
  final Loan loan;
  final AccountRow payment;

  /// Base currency code.
  final String base;
}
