import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/balance_sql.dart';
import '../../../core/db/repository_guard.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/fx_converter.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/id_generator.dart';
import '../../counterparties/domain/counterparty.dart';
import '../domain/transaction_entry.dart';
import '../domain/transaction_filter.dart';
import '../domain/transaction_repository.dart';
import '../domain/transaction_validator.dart';

const _loanOwned = ValidationFailure({
  'loan': 'Este movimiento pertenece a un préstamo. Se modifica desde el préstamo.',
});

const _goalOwned = ValidationFailure({
  'goal': 'Este movimiento pertenece a una meta. Se modifica desde la meta.',
});

class DriftTransactionRepository implements TransactionRepository {
  DriftTransactionRepository(this._db, this._clock, this._ids, this._counterparties);

  final AppDatabase _db;
  final Clock _clock;
  final IdGenerator _ids;
  final CounterpartyRepository _counterparties;

  // ---------------------------------------------------------------- reads

  @override
  Stream<List<TransactionEntry>> watchTransactions({
    String? accountId,
    TransactionFilter filter = const TransactionFilter(),
    int limit = 500,
  }) {
    final t = _db.transactions;
    final c = _db.counterparties;
    final g = _db.goalContributions;
    // Joined (not looked up afterwards) so the stream also re-emits when a
    // contribution changes, e.g. when its goal is deleted.
    final query =
        _db.select(t).join([
            leftOuterJoin(c, c.id.equalsExp(t.counterpartyId)),
            leftOuterJoin(g, g.transactionId.equalsExp(t.id) & g.deletedAt.isNull()),
          ])
          ..where(t.deletedAt.isNull())
          ..orderBy([OrderingTerm.desc(t.occurredAt), OrderingTerm.desc(t.id)])
          ..limit(limit);
    if (accountId != null) {
      query.where(t.accountId.equals(accountId) | t.toAccountId.equals(accountId));
    }
    final f = filter;
    if (f.from != null) query.where(t.occurredOn.isBiggerOrEqualValue(LocalDates.format(f.from!)));
    if (f.to != null) query.where(t.occurredOn.isSmallerOrEqualValue(LocalDates.format(f.to!)));
    if (f.kinds.isNotEmpty) query.where(t.kind.isIn(f.kinds.map((k) => k.name)));
    if (f.accountIds.isNotEmpty) {
      query.where(t.accountId.isIn(f.accountIds) | t.toAccountId.isIn(f.accountIds));
    }
    if (f.categoryIds.isNotEmpty) query.where(t.categoryId.isIn(f.categoryIds));
    if (f.incomeSourceIds.isNotEmpty) query.where(t.incomeSourceId.isIn(f.incomeSourceIds));
    if (f.minBaseMinor != null) {
      query.where(t.baseAmountMinor.abs().isBiggerOrEqualValue(f.minBaseMinor!));
    }
    if (f.maxBaseMinor != null) {
      query.where(t.baseAmountMinor.abs().isSmallerOrEqualValue(f.maxBaseMinor!));
    }
    return query.watch().asyncMap((rows) async {
      final ids = [for (final r in rows) r.readTable(t).id];
      final tags = await _tagsFor(ids);
      return [
        for (final r in rows)
          _mapRow(
            r.readTable(t),
            r.readTableOrNull(c)?.name,
            tags[r.readTable(t).id],
            r.readTableOrNull(g)?.goalId,
          ),
      ];
    });
  }

  @override
  Future<TransactionEntry?> getById(String id) async {
    final t = _db.transactions;
    final c = _db.counterparties;
    final row = await (_db.select(t).join([
      leftOuterJoin(c, c.id.equalsExp(t.counterpartyId)),
    ])..where(t.id.equals(id) & t.deletedAt.isNull())).getSingleOrNull();
    if (row == null) return null;
    final tags = await _tagsFor([id]);
    return _mapRow(row.readTable(t), row.readTableOrNull(c)?.name, tags[id], await _goalOf(id));
  }

  Future<Map<String, List<String>>> _tagsFor(List<String> transactionIds) async {
    if (transactionIds.isEmpty) return const {};
    final link = _db.transactionTags;
    final tag = _db.tags;
    final rows =
        await (_db.select(link).join([innerJoin(tag, tag.id.equalsExp(link.tagId))])
              ..where(link.transactionId.isIn(transactionIds) & link.deletedAt.isNull())
              ..orderBy([OrderingTerm.asc(tag.name)]))
            .get();
    final result = <String, List<String>>{};
    for (final r in rows) {
      result.putIfAbsent(r.readTable(link).transactionId, () => []).add(r.readTable(tag).name);
    }
    return result;
  }

  @override
  Stream<List<String>> watchRecentCategoryIds(TransactionKind kind, {int limit = 6}) {
    final t = _db.transactions;
    final lastUsed = t.occurredAt.max();
    final lastCreated = t.createdAt.max();
    final query = _db.selectOnly(t)
      ..addColumns([t.categoryId, lastUsed, lastCreated])
      ..where(t.deletedAt.isNull() & t.kind.equals(kind.name) & t.categoryId.isNotNull())
      ..groupBy([t.categoryId])
      ..orderBy([OrderingTerm.desc(lastUsed), OrderingTerm.desc(lastCreated)])
      ..limit(limit);
    return query.watch().map((rows) => [for (final r in rows) r.read(t.categoryId)!]);
  }

  @override
  Stream<List<String>> watchRecentAccountIds() {
    final t = _db.transactions;
    final lastCreated = t.createdAt.max();
    final query = _db.selectOnly(t)
      ..addColumns([t.accountId, lastCreated])
      ..where(
        t.deletedAt.isNull() &
            t.kind.equals(TransactionKind.adjustment.name).not() &
            t.origin.isNotIn([
              TransactionOrigin.recurring.name,
              TransactionOrigin.importCsv.name,
              TransactionOrigin.importJson.name,
            ]),
      )
      ..groupBy([t.accountId])
      ..orderBy([OrderingTerm.desc(lastCreated)]);
    return query.watch().map((rows) => [for (final r in rows) r.read(t.accountId)!]);
  }

  @override
  Stream<PeriodTotals> watchTotals({required DateTime from, required DateTime to}) {
    return _db
        .customSelect(
          'SELECT '
          "COALESCE(SUM(CASE WHEN kind = 'income' THEN base_amount_minor END), 0) AS income, "
          "COALESCE(SUM(CASE WHEN kind = 'expense' THEN base_amount_minor END), 0) AS expense "
          'FROM transactions '
          'WHERE deleted_at IS NULL AND occurred_on BETWEEN ?1 AND ?2',
          variables: [
            Variable.withString(LocalDates.format(from)),
            Variable.withString(LocalDates.format(to)),
          ],
          readsFrom: {_db.transactions},
        )
        .watchSingle()
        .map(
          (row) => (
            incomeBaseMinor: row.read<int>('income'),
            expenseBaseMinor: row.read<int>('expense'),
          ),
        );
  }

  @override
  Future<Set<String>> existingExternalRefs(Iterable<String> refs) async {
    final result = <String>{};
    final list = refs.toList();
    // Chunked to stay under SQLite's bound-variable limit.
    for (var i = 0; i < list.length; i += 500) {
      final chunk = list.sublist(i, i + 500 > list.length ? list.length : i + 500);
      final rows =
          await (_db.selectOnly(_db.transactions)
                ..addColumns([_db.transactions.externalRef])
                ..where(
                  _db.transactions.deletedAt.isNull() & _db.transactions.externalRef.isIn(chunk),
                ))
              .map((r) => r.read(_db.transactions.externalRef))
              .get();
      result.addAll(rows.whereType<String>());
    }
    return result;
  }

  @override
  Future<int?> latestRate(String fromCurrency, String toCurrency) async {
    final today = LocalDates.format(_clock.now());
    final current = await rateOnOrBefore(fromCurrency, toCurrency, today);
    if (current != null) return current.rateE8;
    // Only future rates: the nearest one is a better guess than none.
    final r = _db.exchangeRates;
    final row =
        await (_db.select(r)
              ..where(
                (x) =>
                    x.deletedAt.isNull() &
                    x.fromCurrency.equals(fromCurrency) &
                    x.toCurrency.equals(toCurrency),
              )
              ..orderBy([
                (x) => OrderingTerm.asc(x.effectiveOn),
                (x) => OrderingTerm.desc(x.createdAt),
              ])
              ..limit(1))
            .getSingleOrNull();
    return row?.rateE8;
  }

  @override
  Future<({int rateE8, String effectiveOn})?> rateOnOrBefore(
    String from,
    String to,
    String onDate,
  ) async {
    final r = _db.exchangeRates;
    final row =
        await (_db.select(r)
              ..where(
                (x) =>
                    x.deletedAt.isNull() &
                    x.fromCurrency.equals(from) &
                    x.toCurrency.equals(to) &
                    x.effectiveOn.isSmallerOrEqualValue(onDate),
              )
              ..orderBy([
                (x) => OrderingTerm.desc(x.effectiveOn),
                (x) => OrderingTerm.desc(x.createdAt),
              ])
              ..limit(1))
            .getSingleOrNull();
    return row == null ? null : (rateE8: row.rateE8, effectiveOn: row.effectiveOn);
  }

  // --------------------------------------------------------------- writes

  @override
  Future<Result<TransactionEntry>> save(TransactionDraft input) =>
      guardStorage('transaction.save', () async {
        final saved = await _db.transaction<Result<String>>(() async {
          final blocked = await _ownedByModuleGuard(input);
          if (blocked != null) return Err(blocked);
          return writeInCurrentTransaction(input);
        });
        return switch (saved) {
          Ok(:final value) => _loadOrFail(value),
          Err(:final failure) => Err(failure),
        };
      });

  /// Loan movements belong to the loan module, and the transfers of live
  /// goal contributions to the goals module: the public paths refuse to edit
  /// one, or to write on a hidden loan account. Those repositories go
  /// through [writeInCurrentTransaction] instead.
  Future<Failure?> _ownedByModuleGuard(TransactionDraft d) async {
    final id = d.id;
    if (id != null && await _isLoanLinked(id, includeDeleted: false)) return _loanOwned;
    if (id != null && await _goalOf(id) != null) return _goalOwned;
    final ids = [d.accountId, if (d.toAccountId != null) d.toAccountId!];
    final loanAccounts = await (_db.select(
      _db.accounts,
    )..where((a) => a.id.isIn(ids) & a.type.isIn(const ['loanPayable', 'loanReceivable']))).get();
    return loanAccounts.isEmpty ? null : _loanOwned;
  }

  Future<bool> _isLoanLinked(String id, {required bool includeDeleted}) async {
    final row =
        await (_db.select(_db.transactions)..where(
              (t) =>
                  t.id.equals(id) & (includeDeleted ? const Constant(true) : t.deletedAt.isNull()),
            ))
            .getSingleOrNull();
    return row?.loanId != null;
  }

  /// Goal of the live contribution backed by transaction [id], if any.
  Future<String?> _goalOf(String id) async {
    final row =
        await (_db.select(_db.goalContributions)
              ..where((c) => c.transactionId.equals(id) & c.deletedAt.isNull())
              ..limit(1))
            .getSingleOrNull();
    return row?.goalId;
  }

  /// Normalizes and writes [input] without opening a DB transaction or
  /// guarding storage errors: the caller must already be inside
  /// `_db.transaction`. Returns the saved id.
  ///
  /// [generatedStamp] marks a row the app writes by itself: it is its
  /// `updatedAt` (see `GeneratedStamp`), and the rate, taken from the stored
  /// ones, is not stored again.
  Future<Result<String>> writeInCurrentTransaction(TransactionDraft input, {int? generatedStamp}) =>
      _write(_normalize(input), generatedStamp: generatedStamp);

  Future<Result<TransactionEntry>> _loadOrFail(String id) async {
    final entry = await getById(id);
    return entry == null ? const Err(NotFoundFailure()) : Ok(entry);
  }

  TransactionDraft _normalize(TransactionDraft d) {
    final counterparty = d.counterpartyName?.trim();
    final note = d.note?.trim();
    final isTransfer = d.kind == TransactionKind.transfer;
    return d.copyWith(
      description: d.description.trim(),
      note: (note == null || note.isEmpty) ? null : note,
      tags: TransactionValidator.parseTags(d.tags.join(',')),
      toAccountId: isTransfer ? d.toAccountId : null,
      toAmountMinor: isTransfer ? d.toAmountMinor : null,
      incomeSourceId: d.kind == TransactionKind.income ? d.incomeSourceId : null,
      paymentMethod: d.kind == TransactionKind.expense ? d.paymentMethod : null,
      counterpartyName: (isTransfer || counterparty == null || counterparty.isEmpty)
          ? null
          : counterparty,
    );
  }

  /// Must run inside a DB transaction. Returns the saved id.
  Future<Result<String>> _write(TransactionDraft d, {int? generatedStamp}) async {
    final settings = await _db.select(_db.userSettings).getSingle();
    final baseCurrency = settings.baseCurrency;

    final accountRows = await (_db.select(_db.accounts)..where((a) => a.deletedAt.isNull())).get();
    final accounts = <String, AccountFacts>{
      for (final a in accountRows) a.id: (currencyCode: a.currencyCode, isArchived: a.isArchived),
    };
    final errors = TransactionValidator.validate(d, accounts: accounts, baseCurrency: baseCurrency);
    if (errors.isNotEmpty) return Err(ValidationFailure(errors));

    final currency = Currency.of(accounts[d.accountId]!.currencyCode);
    final base = Currency.of(baseCurrency);
    final rate = currency == base ? kFxOne : d.fxRateE8!;
    final int baseAmount;
    try {
      baseAmount = FxConverter.convert(
        amountMinor: d.amountMinor,
        from: currency,
        to: base,
        rateE8: rate,
      );
    } on ArgumentError {
      return const Err(ValidationFailure({'amount': 'Monto fuera de rango'}));
    }

    String? toCurrencyCode;
    int? toAmount;
    if (d.kind == TransactionKind.transfer) {
      toCurrencyCode = accounts[d.toAccountId]!.currencyCode;
      toAmount = toCurrencyCode == currency.code ? d.amountMinor : d.toAmountMinor;
    }

    String? counterpartyId;
    final counterpartyName = d.counterpartyName;
    if (counterpartyName != null) {
      counterpartyId = await _counterparties.findOrCreate(
        counterpartyName,
        d.kind == TransactionKind.income ? CounterpartyType.payer : CounterpartyType.merchant,
      );
    }

    final now = _clock.nowUtcMs();
    if (generatedStamp != null) _clock.observe(generatedStamp);
    final companion = TransactionsCompanion(
      kind: Value(d.kind.name),
      status: Value(d.status.name),
      occurredAt: Value(d.occurredAt.toUtc().millisecondsSinceEpoch),
      occurredOn: Value(LocalDates.format(d.occurredAt)),
      accountId: Value(d.accountId),
      amountMinor: Value(d.amountMinor),
      currencyCode: Value(currency.code),
      toAccountId: Value(d.toAccountId),
      toAmountMinor: Value(toAmount),
      toCurrencyCode: Value(toCurrencyCode),
      fxRateE8: Value(rate),
      baseAmountMinor: Value(baseAmount),
      categoryId: Value(d.categoryId),
      incomeSourceId: Value(d.incomeSourceId),
      counterpartyId: Value(counterpartyId),
      paymentMethod: Value(d.paymentMethod?.name),
      description: Value(d.description),
      note: Value(d.note),
      origin: Value(d.origin.name),
      externalRef: Value(d.externalRef),
      recurringRuleId: Value(d.recurringRuleId),
      recurringDueOn: Value(d.recurringDueOn),
      loanId: Value(d.loanId),
      updatedAt: Value(generatedStamp ?? now),
      syncState: const Value(1),
    );

    final String id;
    final existingId = d.id;
    // A caller-chosen id (a rule-born row with a deterministic id) that has
    // no row yet is an insert; a tombstoned row still counts as existing.
    final isNew =
        existingId == null ||
        await (_db.select(
              _db.transactions,
            )..where((t) => t.id.equals(existingId))).getSingleOrNull() ==
            null;
    if (isNew) {
      id = existingId ?? _ids.next();
      await _db
          .into(_db.transactions)
          .insert(companion.copyWith(id: Value(id), createdAt: Value(now)));
    } else {
      id = existingId;
      // Provenance is fixed at insert: an edit (e.g. from the form, which
      // does not carry these fields) must not unlink a recurring occurrence
      // or a loan payment.
      final count =
          await (_db.update(
            _db.transactions,
          )..where((t) => t.id.equals(id) & t.deletedAt.isNull())).write(
            companion.copyWith(
              origin: const Value.absent(),
              externalRef: const Value.absent(),
              recurringRuleId: const Value.absent(),
              recurringDueOn: const Value.absent(),
              loanId: const Value.absent(),
              // A linked online-purchase part stays linked while it is an
              // expense; turning it into another kind drops the link.
              onlinePurchaseId: d.kind == TransactionKind.expense
                  ? const Value.absent()
                  : const Value(null),
              purchaseRole: d.kind == TransactionKind.expense
                  ? const Value.absent()
                  : const Value(null),
            ),
          );
      if (count == 0) return const Err(NotFoundFailure());
    }

    await _replaceTags(id, d.tags, now);
    if (currency != base && generatedStamp == null && d.origin != TransactionOrigin.recurring) {
      await _rememberRate(currency.code, base.code, rate, d.occurredAt, now);
    }
    return Ok(id);
  }

  Future<void> _replaceTags(String transactionId, List<String> tags, int now) async {
    await (_db.update(
      _db.transactionTags,
    )..where((l) => l.transactionId.equals(transactionId) & l.deletedAt.isNull())).write(
      TransactionTagsCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncState: const Value(1),
      ),
    );
    for (final name in tags) {
      final tagId = await _findOrCreateTag(name, now);
      await _db
          .into(_db.transactionTags)
          .insert(
            TransactionTagsCompanion.insert(
              id: _ids.next(),
              createdAt: now,
              updatedAt: now,
              transactionId: transactionId,
              tagId: tagId,
            ),
          );
    }
  }

  Future<String> _findOrCreateTag(String name, int now) async {
    final existing =
        await (_db.select(_db.tags)
              ..where((t) => t.deletedAt.isNull() & t.name.lower().equals(name.toLowerCase()))
              ..limit(1))
            .getSingleOrNull();
    if (existing != null) return existing.id;
    final id = _ids.next();
    await _db
        .into(_db.tags)
        .insert(TagsCompanion.insert(id: id, createdAt: now, updatedAt: now, name: name));
    return id;
  }

  Future<void> _rememberRate(String from, String to, int rate, DateTime on, int now) async {
    final date = LocalDates.format(on);
    final sameDay =
        await (_db.select(_db.exchangeRates)
              ..where(
                (x) =>
                    x.deletedAt.isNull() &
                    x.fromCurrency.equals(from) &
                    x.toCurrency.equals(to) &
                    x.effectiveOn.equals(date) &
                    x.rateE8.equals(rate),
              )
              ..limit(1))
            .getSingleOrNull();
    if (sameDay != null) return;
    await _db
        .into(_db.exchangeRates)
        .insert(
          ExchangeRatesCompanion.insert(
            id: _ids.next(),
            createdAt: now,
            updatedAt: now,
            fromCurrency: from,
            toCurrency: to,
            rateE8: rate,
            effectiveOn: date,
          ),
        );
  }

  @override
  Future<Result<void>> delete(String id) => _setDeleted(id, deleted: true);

  @override
  Future<Result<void>> restore(String id) => _setDeleted(id, deleted: false);

  Future<Result<void>> _setDeleted(String id, {required bool deleted}) =>
      guardStorage('transaction.delete', () async {
        if (await _isLoanLinked(id, includeDeleted: true)) return const Err(_loanOwned);
        if (await _goalOf(id) != null) return const Err(_goalOwned);
        final now = _clock.nowUtcMs();
        final count =
            await (_db.update(_db.transactions)..where(
                  (t) =>
                      t.id.equals(id) & (deleted ? t.deletedAt.isNull() : t.deletedAt.isNotNull()),
                ))
                .write(
                  TransactionsCompanion(
                    deletedAt: Value(deleted ? now : null),
                    // Deleting an online-purchase part unlinks it; a restore
                    // does not link it back.
                    onlinePurchaseId: deleted ? const Value(null) : const Value.absent(),
                    purchaseRole: deleted ? const Value(null) : const Value.absent(),
                    updatedAt: Value(now),
                    syncState: const Value(1),
                  ),
                );
        return count == 0 ? const Err(NotFoundFailure()) : const Ok(null);
      });

  @override
  Future<Result<void>> adjustBalance({
    required String accountId,
    required int targetMinor,
    required DateTime when,
    int? fxRateE8,
  }) => guardStorage(
    'transaction.adjust',
    () => _db.transaction(() async {
      // Read now, not when the dialog opened: a sync may have moved it since.
      final row = await _db
          .customSelect(
            'SELECT $accountBalanceSql AS balance FROM accounts a '
            'WHERE a.id = ?1 AND a.deleted_at IS NULL',
            variables: [Variable.withString(accountId)],
            readsFrom: {_db.accounts, _db.transactions},
          )
          .getSingleOrNull();
      if (row == null) return const Err(NotFoundFailure());
      final difference = targetMinor - row.read<int>('balance');
      if (difference == 0) return const Ok(null);
      final result = await save(
        TransactionDraft(
          kind: TransactionKind.adjustment,
          accountId: accountId,
          amountMinor: difference,
          occurredAt: when,
          fxRateE8: fxRateE8,
          description: 'Ajuste de saldo',
        ),
      );
      return switch (result) {
        Ok() => const Ok(null),
        Err(:final failure) => Err(failure),
      };
    }),
  );

  // ------------------------------------------------------------- mapping

  /// The moment [occurredAtMs] on this device, kept on the day the movement
  /// was saved with ([occurredOn], what totals and filters use). In another
  /// time zone the clock may be on the day before or after.
  static DateTime _localMoment(int occurredAtMs, String occurredOn) {
    final local = DateTime.fromMillisecondsSinceEpoch(occurredAtMs, isUtc: true).toLocal();
    if (LocalDates.format(local) == occurredOn) return local;
    final day = LocalDates.parse(occurredOn);
    return DateTime(day.year, day.month, day.day, local.hour, local.minute, local.second);
  }

  TransactionEntry _mapRow(
    TransactionRow r,
    String? counterpartyName,
    List<String>? tags,
    String? goalId,
  ) => TransactionEntry(
    id: r.id,
    kind: TransactionKind.values.byName(r.kind),
    status: TransactionStatus.values.byName(r.status),
    occurredAt: _localMoment(r.occurredAt, r.occurredOn),
    accountId: r.accountId,
    amountMinor: r.amountMinor,
    currencyCode: r.currencyCode,
    fxRateE8: r.fxRateE8,
    baseAmountMinor: r.baseAmountMinor,
    origin: TransactionOrigin.values.byName(r.origin),
    toAccountId: r.toAccountId,
    toAmountMinor: r.toAmountMinor,
    toCurrencyCode: r.toCurrencyCode,
    categoryId: r.categoryId,
    incomeSourceId: r.incomeSourceId,
    counterpartyId: r.counterpartyId,
    counterpartyName: counterpartyName,
    paymentMethod: r.paymentMethod == null ? null : PaymentMethod.values.byName(r.paymentMethod!),
    description: r.description,
    note: r.note,
    tags: tags ?? const [],
    externalRef: r.externalRef,
    recurringRuleId: r.recurringRuleId,
    recurringDueOn: r.recurringDueOn,
    loanId: r.loanId,
    goalId: goalId,
  );
}
