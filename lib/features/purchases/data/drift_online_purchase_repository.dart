import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/repository_guard.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/fx_converter.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/id_generator.dart';
import '../../loans/domain/card_plan_kind.dart';
import '../../transactions/data/drift_transaction_repository.dart';
import '../../transactions/domain/transaction_entry.dart';
import '../domain/customs_estimate.dart';
import '../domain/online_purchase.dart';
import '../domain/online_purchase_repository.dart';
import 'customs_category.dart';

const _missingRate = ValidationFailure({'fxRate': 'Falta la tasa de cambio'});
const _notOrdered = ValidationFailure({'status': 'Esta compra ya no está pedida'});
const _loanAccount = ValidationFailure({'account': 'Elige una cuenta que no sea de un préstamo'});

/// Thrown inside a DB transaction to roll it back; never leaves this file.
class _Rollback implements Exception {
  const _Rollback(this.failure);
  final Failure failure;
}

class DriftOnlinePurchaseRepository implements OnlinePurchaseRepository {
  DriftOnlinePurchaseRepository(this._db, this._clock, this._ids, this._txs);

  static const maxNameLength = 80;

  final AppDatabase _db;
  final Clock _clock;
  final IdGenerator _ids;
  final DriftTransactionRepository _txs;

  // ---------------------------------------------------------------- reads

  Stream<void> get _changes => _db
      .customSelect('SELECT 1', readsFrom: {_db.onlinePurchases, _db.transactions, _db.loans})
      .watch();

  @override
  Stream<List<OnlinePurchase>> watchAll() => _changes.asyncMap((_) => _load());

  @override
  Stream<OnlinePurchase?> watch(String id) => _changes.asyncMap((_) async {
    final list = await _load(id: id);
    return list.isEmpty ? null : list.single;
  });

  Future<List<OnlinePurchase>> _load({String? id}) async {
    final query = _db.select(_db.onlinePurchases)
      ..where((p) => p.deletedAt.isNull() & (id == null ? const Constant(true) : p.id.equals(id)))
      ..orderBy([
        (p) => OrderingTerm(
          expression: p.status.equals(PurchaseStatus.ordered.name),
          mode: OrderingMode.desc,
        ),
        (p) => OrderingTerm.desc(p.orderedOn),
        (p) => OrderingTerm.desc(p.createdAt),
      ]);
    final rows = await query.get();
    if (rows.isEmpty) return const [];
    final ids = [for (final r in rows) r.id];

    final parts = <String, List<PurchasePart>>{};
    final linked = await (_db.select(
      _db.transactions,
    )..where((t) => t.deletedAt.isNull() & t.onlinePurchaseId.isIn(ids))).get();
    for (final t in linked) {
      parts.putIfAbsent(t.onlinePurchaseId!, () => []).add((
        role: PurchaseRole.values.byName(t.purchaseRole!),
        transactionId: t.id,
        baseAmountMinor: t.baseAmountMinor,
      ));
    }
    for (final list in parts.values) {
      list.sort((a, b) => a.role.index.compareTo(b.role.index));
    }

    final planBase = <String, int?>{};
    for (final r in rows) {
      final loanId = r.productLoanId;
      if (loanId != null && !planBase.containsKey(loanId)) {
        planBase[loanId] = await _planBaseMinor(loanId, r);
      }
    }

    return [
      for (final r in rows)
        _map(
          r,
          parts[r.id] ?? const [],
          r.productLoanId == null ? null : planBase[r.productLoanId],
        ),
    ];
  }

  /// Principal of a live card plan in the base currency: converted with the
  /// rate stored on the plan's purchase expense, else (USD plans) with the
  /// purchase's own estimate rate. Null when it cannot be valued.
  Future<int?> _planBaseMinor(String loanId, OnlinePurchaseRow purchase) async {
    final loan = await (_db.select(
      _db.loans,
    )..where((l) => l.id.equals(loanId) & l.deletedAt.isNull())).getSingleOrNull();
    if (loan == null) return null;
    if (loan.currencyCode == purchase.baseCurrency) return loan.principalMinor;
    final expense =
        await (_db.select(_db.transactions)
              ..where(
                (t) =>
                    t.loanId.equals(loanId) &
                    t.accountId.equals(loan.accountId) &
                    t.kind.equals('expense') &
                    t.deletedAt.isNull(),
              )
              ..limit(1))
            .getSingleOrNull();
    final rate =
        expense?.fxRateE8 ?? (loan.currencyCode == Currency.usd.code ? purchase.fxRateE8 : null);
    if (rate == null) return null;
    return FxConverter.convert(
      amountMinor: loan.principalMinor,
      from: Currency.of(loan.currencyCode),
      to: Currency.of(purchase.baseCurrency),
      rateE8: rate,
    );
  }

  static OnlinePurchase _map(OnlinePurchaseRow r, List<PurchasePart> parts, int? planBase) =>
      OnlinePurchase(
        id: r.id,
        name: r.name,
        status: PurchaseStatus.values.byName(r.status),
        orderedOn: r.orderedOn,
        courierId: r.courierId,
        baseCurrency: r.baseCurrency,
        priceUsdMinor: r.priceUsdMinor,
        shippingUsdMinor: r.shippingUsdMinor,
        weightTenthsLb: r.weightTenthsLb,
        dutyBp: r.dutyBp,
        itbisBp: r.itbisBp,
        thresholdUsdMinor: r.thresholdUsdMinor,
        fxRateE8: r.fxRateE8,
        estProductMinor: r.estProductMinor,
        estCourierMinor: r.estCourierMinor,
        estTaxesMinor: r.estTaxesMinor,
        estTotalMinor: r.estTotalMinor,
        productLoanId: r.productLoanId,
        productLoanBaseMinor: planBase,
        note: r.note,
        parts: parts,
      );

  // --------------------------------------------------------------- writes

  @override
  Future<Result<String>> createFromEstimate({
    required String name,
    required CustomsInput input,
    required CustomsEstimate estimate,
    String? courierId,
    required String orderedOn,
  }) => _run('onlinePurchase.create', () async {
    final trimmed = name.trim();
    final errors = <String, String>{};
    if (trimmed.isEmpty) errors['name'] = 'Escribe un nombre';
    if (trimmed.length > maxNameLength) errors['name'] = 'Máximo $maxNameLength caracteres';
    if (!_isDate(orderedOn)) errors['orderedOn'] = 'Fecha no válida';
    if (input.priceUsdMinor < 0 ||
        input.shippingUsdMinor < 0 ||
        input.weightTenthsLb < 0 ||
        input.thresholdUsdMinor < 0 ||
        input.fxRateE8 <= 0 ||
        !_isBp(input.dutyBp) ||
        !_isBp(input.itbisBp) ||
        estimate.productMinor < 0 ||
        estimate.courierMinor < 0 ||
        estimate.taxesMinor < 0) {
      errors['estimate'] = 'Revisa los valores de la estimación';
    }
    if (courierId != null) {
      final courier = await (_db.select(
        _db.couriers,
      )..where((c) => c.id.equals(courierId) & c.deletedAt.isNull())).getSingleOrNull();
      if (courier == null) errors['courier'] = 'Courier no encontrado';
    }
    if (errors.isNotEmpty) throw _Rollback(ValidationFailure(errors));

    final now = _clock.nowUtcMs();
    final id = _ids.next();
    await _db
        .into(_db.onlinePurchases)
        .insert(
          OnlinePurchasesCompanion.insert(
            id: id,
            createdAt: now,
            updatedAt: now,
            name: trimmed,
            orderedOn: orderedOn,
            courierId: Value(courierId),
            baseCurrency: input.baseCurrency,
            priceUsdMinor: input.priceUsdMinor,
            shippingUsdMinor: input.shippingUsdMinor,
            weightTenthsLb: input.weightTenthsLb,
            dutyBp: input.dutyBp,
            itbisBp: input.itbisBp,
            thresholdUsdMinor: input.thresholdUsdMinor,
            fxRateE8: input.fxRateE8,
            estProductMinor: estimate.productMinor,
            estCourierMinor: estimate.courierMinor,
            estTaxesMinor: estimate.taxesMinor,
            // Sum of the parts (the table CHECK requires it).
            estTotalMinor: estimate.productMinor + estimate.courierMinor + estimate.taxesMinor,
          ),
        );
    return id;
  });

  @override
  Future<Result<void>> receive(String id, {required ReceiveDraft d}) =>
      _run('onlinePurchase.receive', () async {
        final purchase = await _livePurchase(id);
        if (purchase.status != PurchaseStatus.ordered.name) throw const _Rollback(_notOrdered);
        final now = _clock.nowUtcMs();

        String? productLoanId;
        switch (d.product) {
          case null:
            break;
          case final NewExpense e:
            await _writeExpense(purchase, PurchaseRole.product, e, now);
          case LinkExpense(:final transactionId):
            await _linkExpense(purchase.id, transactionId, now);
          case LinkCardPlan(:final loanId):
            await _checkCardPlan(loanId, purchase.id);
            productLoanId = loanId;
        }
        if (d.courier case final e?) await _writeExpense(purchase, PurchaseRole.courier, e, now);
        if (d.taxes case final e?) await _writeExpense(purchase, PurchaseRole.taxes, e, now);

        await (_db.update(_db.onlinePurchases)..where((p) => p.id.equals(id))).write(
          OnlinePurchasesCompanion(
            status: Value(PurchaseStatus.received.name),
            productLoanId: productLoanId == null ? const Value.absent() : Value(productLoanId),
            updatedAt: Value(now),
            syncState: const Value(1),
          ),
        );
      });

  @override
  Future<Result<void>> cancel(String id) => _run('onlinePurchase.cancel', () async {
    final purchase = await _livePurchase(id);
    if (purchase.status != PurchaseStatus.ordered.name) throw const _Rollback(_notOrdered);
    await (_db.update(_db.onlinePurchases)..where((p) => p.id.equals(id))).write(
      OnlinePurchasesCompanion(
        status: Value(PurchaseStatus.cancelled.name),
        updatedAt: Value(_clock.nowUtcMs()),
        syncState: const Value(1),
      ),
    );
  });

  @override
  Future<Result<void>> delete(String id) => _run('onlinePurchase.delete', () async {
    await _livePurchase(id);
    final now = _clock.nowUtcMs();
    await (_db.update(_db.transactions)..where((t) => t.onlinePurchaseId.equals(id))).write(
      TransactionsCompanion(
        onlinePurchaseId: const Value(null),
        purchaseRole: const Value(null),
        updatedAt: Value(now),
        syncState: const Value(1),
      ),
    );
    await (_db.update(_db.onlinePurchases)..where((p) => p.id.equals(id))).write(
      OnlinePurchasesCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncState: const Value(1),
      ),
    );
  });

  // -------------------------------------------------------------- helpers

  Future<OnlinePurchaseRow> _livePurchase(String id) async {
    final row = await (_db.select(
      _db.onlinePurchases,
    )..where((p) => p.id.equals(id) & p.deletedAt.isNull())).getSingleOrNull();
    if (row == null) throw const _Rollback(NotFoundFailure());
    return row;
  }

  /// Writes a new expense through the transaction rules (original currency,
  /// rate, base amount) and links it to [purchase] with [role].
  Future<void> _writeExpense(
    OnlinePurchaseRow purchase,
    PurchaseRole role,
    NewExpense e,
    int now,
  ) async {
    if (!_isDate(e.occurredOn)) {
      throw const _Rollback(ValidationFailure({'occurredOn': 'Fecha no válida'}));
    }
    final account = await (_db.select(
      _db.accounts,
    )..where((a) => a.id.equals(e.accountId) & a.deletedAt.isNull())).getSingleOrNull();
    if (account == null) throw const _Rollback(NotFoundFailure('No se encontró la cuenta'));
    if (account.type == 'loanPayable' || account.type == 'loanReceivable') {
      throw const _Rollback(_loanAccount);
    }
    final base = (await _db.select(_db.userSettings).getSingle()).baseCurrency;
    var rate = e.fxRateE8;
    if (account.currencyCode == base) {
      rate = null;
    } else if (rate == null) {
      final known = await _txs.rateOnOrBefore(account.currencyCode, base, e.occurredOn);
      if (known == null) throw const _Rollback(_missingRate);
      rate = known.rateE8;
    }
    final categoryId =
        e.categoryId ??
        (role == PurchaseRole.product ? null : await CustomsCategory.findOrCreate(_db, _ids, now));
    final day = LocalDates.parse(e.occurredOn);
    final saved = await _txs.writeInCurrentTransaction(
      TransactionDraft(
        kind: TransactionKind.expense,
        accountId: e.accountId,
        amountMinor: e.amountMinor,
        fxRateE8: rate,
        categoryId: categoryId,
        occurredAt: DateTime(day.year, day.month, day.day, 12),
        description: _description(purchase.name, role),
      ),
    );
    final txId = switch (saved) {
      Ok(:final value) => value,
      Err(:final failure) => throw _Rollback(failure),
    };
    await _setLink(txId, purchase.id, role, now);
  }

  static String _description(String name, PurchaseRole role) => switch (role) {
    PurchaseRole.product => name,
    PurchaseRole.courier => 'Courier: $name',
    PurchaseRole.taxes => 'Impuestos y aduana: $name',
  };

  Future<void> _linkExpense(String purchaseId, String transactionId, int now) async {
    final tx = await (_db.select(
      _db.transactions,
    )..where((t) => t.id.equals(transactionId) & t.deletedAt.isNull())).getSingleOrNull();
    if (tx == null) throw const _Rollback(NotFoundFailure('No se encontró el gasto'));
    if (tx.kind != TransactionKind.expense.name) {
      throw const _Rollback(ValidationFailure({'product': 'Solo se puede enlazar un gasto'}));
    }
    if (tx.loanId != null) {
      throw const _Rollback(
        ValidationFailure({'product': 'Este gasto pertenece a un préstamo o plan de tarjeta'}),
      );
    }
    if (tx.onlinePurchaseId != null) {
      throw const _Rollback(
        ValidationFailure({'product': 'Este gasto ya está enlazado a otra compra'}),
      );
    }
    await _setLink(transactionId, purchaseId, PurchaseRole.product, now);
  }

  /// [loanId] must be a live installment purchase not already linked to
  /// another live purchase.
  Future<void> _checkCardPlan(String loanId, String purchaseId) async {
    final loan = await (_db.select(
      _db.loans,
    )..where((l) => l.id.equals(loanId) & l.deletedAt.isNull())).getSingleOrNull();
    if (loan == null) throw const _Rollback(NotFoundFailure('No se encontró el plan'));
    if (loan.cardPlanKind != CardPlanKind.installmentPurchase.name) {
      throw const _Rollback(
        ValidationFailure({'product': 'Solo se puede enlazar una compra en cuotas'}),
      );
    }
    final taken =
        await (_db.select(_db.onlinePurchases)
              ..where(
                (p) =>
                    p.deletedAt.isNull() &
                    p.productLoanId.equals(loanId) &
                    p.id.equals(purchaseId).not(),
              )
              ..limit(1))
            .getSingleOrNull();
    if (taken != null) {
      throw const _Rollback(
        ValidationFailure({'product': 'Ese plan ya está enlazado a otra compra'}),
      );
    }
  }

  /// Only the link columns change: amount and category stay as they are.
  Future<void> _setLink(String transactionId, String purchaseId, PurchaseRole role, int now) =>
      (_db.update(_db.transactions)..where((t) => t.id.equals(transactionId))).write(
        TransactionsCompanion(
          onlinePurchaseId: Value(purchaseId),
          purchaseRole: Value(role.name),
          updatedAt: Value(now),
          syncState: const Value(1),
        ),
      );

  static bool _isBp(int bp) => bp >= 0 && bp <= 10000;

  static bool _isDate(String value) {
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) return false;
    return LocalDates.format(LocalDates.parse(value)) == value;
  }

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
}
