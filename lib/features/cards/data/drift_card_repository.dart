import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/repository_guard.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/id_generator.dart';
import '../domain/card_cycle.dart';
import '../domain/card_repository.dart';
import 'card_charges_category.dart';

class DriftCardRepository implements CardRepository {
  DriftCardRepository(this._db, this._clock, this._ids);

  final AppDatabase _db;
  final Clock _clock;
  final IdGenerator _ids;

  /// Re-reads whenever accounts, transactions or notes change.
  Stream<void> get _changes => _db
      .customSelect('SELECT 1', readsFrom: {_db.accounts, _db.transactions, _db.cardStatementNotes})
      .watch();

  @override
  Stream<CardCycleView?> watchCycle(String accountId) =>
      _changes.asyncMap((_) async => (await _load(accountId: accountId))[accountId]);

  @override
  Stream<Map<String, CardCycleView>> watchCycles() => _changes.asyncMap((_) => _load());

  Future<Map<String, CardCycleView>> _load({String? accountId}) async {
    final today = _clock.now();
    final cardsQuery = _db.select(_db.accounts)
      ..where(
        (a) =>
            a.deletedAt.isNull() &
            a.type.equals('creditCard') &
            a.statementDay.isNotNull() &
            (accountId == null ? const Constant(true) : a.id.equals(accountId)),
      );
    final result = <String, CardCycleView>{};
    for (final card in await cardsQuery.get()) {
      final dates = cardCycleDates(
        statementDay: card.statementDay!,
        paymentDueDay: card.paymentDueDay,
        today: today,
      );
      final cut = LocalDates.format(dates.lastStatementOn);

      final txs =
          await (_db.select(_db.transactions)..where(
                (t) =>
                    t.deletedAt.isNull() &
                    (t.accountId.equals(card.id) |
                        (t.toAccountId.equals(card.id) & t.kind.equals('transfer'))),
              ))
              .get();
      var balanceAtStatement = 0;
      final since = <CardMovement>[];
      void apply(String on, int signed) {
        if (on.compareTo(cut) <= 0) {
          balanceAtStatement += signed;
        } else if (signed != 0) {
          since.add((occurredOn: on, amountMinor: signed.abs(), isCharge: signed < 0));
        }
      }

      // The opening balance belongs to the cycle of its own date.
      apply(card.openingDate, card.openingBalanceMinor);

      for (final t in txs) {
        // Same sign rules as the account balance (`accountBalanceSql`).
        if (t.accountId == card.id) {
          apply(t.occurredOn, switch (t.kind) {
            'expense' || 'transfer' => -t.amountMinor,
            _ => t.amountMinor,
          });
        }
        if (t.toAccountId == card.id && t.kind == 'transfer') {
          apply(t.occurredOn, t.toAmountMinor ?? 0);
        }
      }

      final cycle = computeCardCycle(
        dates: dates,
        balanceAtStatementMinor: balanceAtStatement,
        sinceStatement: since,
      );
      final note =
          await (_db.select(_db.cardStatementNotes)..where(
                (n) =>
                    n.deletedAt.isNull() & n.accountId.equals(card.id) & n.statementOn.equals(cut),
              ))
              .getSingleOrNull();
      result[card.id] = CardCycleView(
        accountId: card.id,
        lastStatementOn: dates.lastStatementOn,
        nextStatementOn: dates.nextStatementOn,
        dueOn: dates.dueOn,
        balanceAtStatementMinor: balanceAtStatement,
        spentSinceStatementMinor: cycle.spentSinceStatementMinor,
        dueFromStatementMinor: cycle.dueFromStatementMinor,
        minPaymentMinor: note?.minPaymentMinor,
      );
    }
    return result;
  }

  @override
  Future<Result<String>> ensureChargesCategory() => guardStorage(
    'card.ensureChargesCategory',
    () => _db.transaction(
      () async => Ok(await CardChargesCategory.findOrCreate(_db, _ids, _clock.nowUtcMs())),
    ),
  );

  @override
  Future<Result<void>> setMinPayment(
    String accountId,
    String statementOn,
    int? minPaymentMinor,
  ) => guardStorage('card.setMinPayment', () async {
    if (minPaymentMinor != null && minPaymentMinor < 0) {
      return const Err(ValidationFailure({'minPayment': 'El pago mínimo no puede ser negativo'}));
    }
    try {
      LocalDates.parse(statementOn);
    } on FormatException {
      return const Err(ValidationFailure({'statementOn': 'Fecha de corte inválida'}));
    }
    return _db.transaction(() async {
      final card =
          await (_db.select(_db.accounts)..where(
                (a) => a.id.equals(accountId) & a.deletedAt.isNull() & a.type.equals('creditCard'),
              ))
              .getSingleOrNull();
      if (card == null) return const Err<void>(NotFoundFailure());

      final now = _clock.nowUtcMs();
      final existing =
          await (_db.select(_db.cardStatementNotes)..where(
                (n) =>
                    n.deletedAt.isNull() &
                    n.accountId.equals(accountId) &
                    n.statementOn.equals(statementOn),
              ))
              .getSingleOrNull();
      if (minPaymentMinor == null) {
        if (existing != null) {
          await (_db.update(_db.cardStatementNotes)..where((n) => n.id.equals(existing.id))).write(
            CardStatementNotesCompanion(
              deletedAt: Value(now),
              updatedAt: Value(now),
              syncState: const Value(1),
            ),
          );
        }
      } else if (existing != null) {
        await (_db.update(_db.cardStatementNotes)..where((n) => n.id.equals(existing.id))).write(
          CardStatementNotesCompanion(
            minPaymentMinor: Value(minPaymentMinor),
            updatedAt: Value(now),
            syncState: const Value(1),
          ),
        );
      } else {
        await _db
            .into(_db.cardStatementNotes)
            .insert(
              CardStatementNotesCompanion.insert(
                id: _ids.next(),
                createdAt: now,
                updatedAt: now,
                accountId: accountId,
                statementOn: statementOn,
                minPaymentMinor: minPaymentMinor,
              ),
            );
      }
      return const Ok<void>(null);
    });
  });
}
