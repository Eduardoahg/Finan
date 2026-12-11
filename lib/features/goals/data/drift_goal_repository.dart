import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/repository_guard.dart';
import '../../../core/money/money.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/id_generator.dart';
import '../../transactions/data/drift_transaction_repository.dart';
import '../../transactions/domain/transaction_entry.dart';
import '../domain/goal.dart';
import '../domain/goal_repository.dart';
import '../domain/goal_validator.dart';

const _amountPositive = ValidationFailure({'amount': 'El monto debe ser mayor que cero'});

const _missingRate = ValidationFailure({'fxRate': 'Falta la tasa de cambio'});

const _loanTypes = ['loanPayable', 'loanReceivable'];

/// Thrown inside a DB transaction to roll it back; never leaves this file.
class _Rollback implements Exception {
  const _Rollback(this.failure);
  final Failure failure;
}

class DriftGoalRepository implements GoalRepository {
  DriftGoalRepository(this._db, this._clock, this._ids, this._txs);

  final AppDatabase _db;
  final Clock _clock;
  final IdGenerator _ids;
  final DriftTransactionRepository _txs;

  /// Goal row + Σ of its live contributions. Static SQL.
  static const String _goalSelect = '''
SELECT g.*,
  COALESCE((
    SELECT SUM(c.amount_minor) FROM goal_contributions c
    WHERE c.goal_id = g.id AND c.deleted_at IS NULL), 0) AS progress_minor
FROM savings_goals g
''';

  /// Per account holding a live goal: balance (computed like the account
  /// balance query) − Σ progress of its non-archived goals. Static SQL.
  static const String _unassignedSelect = '''
SELECT a.id AS account_id,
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
  - COALESCE((
      SELECT SUM(c.amount_minor)
      FROM goal_contributions c
      JOIN savings_goals g ON g.id = c.goal_id
      WHERE g.account_id = a.id AND g.deleted_at IS NULL
        AND g.status <> 'archived' AND c.deleted_at IS NULL), 0)
  AS unassigned_minor
FROM accounts a
WHERE a.deleted_at IS NULL
  AND EXISTS (SELECT 1 FROM savings_goals g WHERE g.account_id = a.id AND g.deleted_at IS NULL)
''';

  Set<TableInfo<Table, dynamic>> get _goalReads => {_db.savingsGoals, _db.goalContributions};

  // ---------------------------------------------------------------- reads

  @override
  Stream<List<Goal>> watchGoals() => _db
      .customSelect(
        '${_goalSelect}WHERE g.deleted_at IS NULL ORDER BY g.name COLLATE NOCASE, g.id',
        readsFrom: _goalReads,
      )
      .watch()
      .map((rows) => [for (final r in rows) _mapGoal(r)]);

  @override
  Stream<Goal?> watchGoal(String id) => _db
      .customSelect(
        '${_goalSelect}WHERE g.id = ?1 AND g.deleted_at IS NULL',
        variables: [Variable.withString(id)],
        readsFrom: _goalReads,
      )
      .watchSingleOrNull()
      .map((r) => r == null ? null : _mapGoal(r));

  Future<Goal?> _loadGoal(String id) async {
    final row = await _db
        .customSelect(
          '${_goalSelect}WHERE g.id = ?1 AND g.deleted_at IS NULL',
          variables: [Variable.withString(id)],
          readsFrom: _goalReads,
        )
        .getSingleOrNull();
    return row == null ? null : _mapGoal(row);
  }

  Goal _mapGoal(QueryRow q) {
    final r = _db.savingsGoals.map(q.data);
    return Goal(
      id: r.id,
      name: r.name,
      targetMinor: r.targetMinor,
      currencyCode: r.currencyCode,
      accountId: r.accountId,
      startOn: r.startOn,
      deadline: r.deadline,
      status: GoalStatus.values.byName(r.status),
      achievedOn: r.achievedOn,
      colorToken: r.colorToken,
      icon: r.icon,
      notes: r.notes,
      progressMinor: q.read<int>('progress_minor'),
    );
  }

  @override
  Stream<List<GoalContribution>> watchContributions(String goalId) =>
      (_db.select(_db.goalContributions)
            ..where((c) => c.goalId.equals(goalId) & c.deletedAt.isNull())
            ..orderBy([
              (c) => OrderingTerm.desc(c.occurredOn),
              (c) => OrderingTerm.desc(c.createdAt),
              (c) => OrderingTerm.desc(c.id),
            ]))
          .watch()
          .map(
            (rows) => [
              for (final r in rows)
                GoalContribution(
                  id: r.id,
                  goalId: r.goalId,
                  kind: ContributionKind.values.byName(r.kind),
                  transactionId: r.transactionId,
                  amountMinor: r.amountMinor,
                  occurredOn: r.occurredOn,
                ),
            ],
          );

  @override
  Stream<Map<String, int>> watchUnassignedByAccount() => _db
      .customSelect(_unassignedSelect, readsFrom: {_db.accounts, _db.transactions, ..._goalReads})
      .watch()
      .map(
        (rows) => {
          for (final r in rows) r.read<String>('account_id'): r.read<int>('unassigned_minor'),
        },
      );

  Future<int> _unassigned(String accountId) async {
    final row = await _db
        .customSelect(
          '${_unassignedSelect}AND a.id = ?1',
          variables: [Variable.withString(accountId)],
          readsFrom: {_db.accounts, _db.transactions, ..._goalReads},
        )
        .getSingleOrNull();
    return row?.read<int>('unassigned_minor') ?? 0;
  }

  // --------------------------------------------------------------- writes

  @override
  Future<Result<Goal>> save(GoalDraft input) => _run('goal.save', () async {
    final d = input.copyWith(name: input.name.trim(), notes: _blankToNull(input.notes));
    final existingId = d.id;
    final existing = existingId == null ? null : await _goalRow(existingId);
    // An edit that keeps the account must work even if the account was
    // archived after the goal was created (e.g. a rename).
    final keepsAccount = existing != null && existing.accountId == d.accountId;
    final rows = await (_db.select(_db.accounts)..where((a) => a.deletedAt.isNull())).get();
    final errors = GoalValidator.validate(
      d,
      accounts: {
        for (final a in rows)
          a.id: (
            currencyCode: a.currencyCode,
            isArchived: a.isArchived && !(keepsAccount && a.id == d.accountId),
          ),
      },
      loanAccountIds: {
        for (final a in rows)
          if (_loanTypes.contains(a.type)) a.id,
      },
    );
    if (errors.isNotEmpty) throw _Rollback(ValidationFailure(errors));

    final now = _clock.nowUtcMs();
    final companion = SavingsGoalsCompanion(
      name: Value(d.name),
      targetMinor: Value(d.targetMinor),
      currencyCode: Value(d.currencyCode),
      accountId: Value(d.accountId),
      startOn: Value(d.startOn),
      deadline: Value(d.deadline),
      colorToken: Value(d.colorToken),
      icon: Value(d.icon),
      notes: Value(d.notes),
      updatedAt: Value(now),
      syncState: const Value(1),
    );

    final String id;
    if (existing == null) {
      id = _ids.next();
      await _db
          .into(_db.savingsGoals)
          .insert(
            companion.copyWith(id: Value(id), createdAt: Value(now), status: const Value('active')),
          );
    } else {
      id = existing.id;
      if (!keepsAccount && await _hasContributions(id)) {
        throw const _Rollback(
          ValidationFailure({'account': 'Con aportes registrados no puedes cambiar la cuenta'}),
        );
      }
      await (_db.update(_db.savingsGoals)..where((g) => g.id.equals(id))).write(companion);
      await _syncStatus(id, _today(), now);
    }
    return (await _loadGoal(id))!;
  });

  @override
  Future<Result<void>> setArchived(String id, {required bool archived}) =>
      _run('goal.setArchived', () async {
        final row = await _goalRow(id);
        final now = _clock.nowUtcMs();
        if (archived) {
          if (row.status == GoalStatus.archived.name) return;
          await _writeStatus(id, GoalStatus.archived, row.achievedOn, now);
          return;
        }
        if (row.status != GoalStatus.archived.name) return;
        // Recomputed from the progress; a goal achieved before archiving
        // keeps its date.
        final goal = (await _loadGoal(id))!;
        final reached = goal.progressMinor >= goal.targetMinor;
        await _writeStatus(
          id,
          reached ? GoalStatus.achieved : GoalStatus.active,
          reached ? (row.achievedOn ?? _today()) : null,
          now,
        );
      });

  @override
  Future<Result<void>> delete(String id) => _run('goal.delete', () async {
    await _goalRow(id);
    final now = _clock.nowUtcMs();
    await (_db.update(_db.savingsGoals)..where((g) => g.id.equals(id))).write(
      SavingsGoalsCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncState: const Value(1),
      ),
    );
    // The transfers stay: once their contribution is gone they are
    // ordinary transfers again.
    await (_db.update(
      _db.goalContributions,
    )..where((c) => c.goalId.equals(id) & c.deletedAt.isNull())).write(
      GoalContributionsCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncState: const Value(1),
      ),
    );
  });

  @override
  Future<Result<String>> deposit(
    String goalId, {
    required String fromAccountId,
    required int amountMinor,
    int? toAmountMinor,
    required String occurredOn,
    int? fxRateE8,
  }) => _run('goal.deposit', () async {
    final goal = await _openGoal(goalId, occurredOn);
    final from = await _transferAccount(fromAccountId);
    _checkAmount(amountMinor);
    final cross = from.currencyCode != goal.currencyCode;
    final credited = cross ? toAmountMinor : amountMinor;
    // A missing or invalid received amount is reported by the transfer
    // validator below.
    final txId = await _writeTransfer(
      goal: goal,
      fromAccountId: from.id,
      fromCurrency: from.currencyCode,
      toAccountId: goal.accountId,
      amountMinor: amountMinor,
      toAmountMinor: cross ? toAmountMinor : null,
      occurredOn: occurredOn,
      fxRateE8: fxRateE8,
    );
    return _insertContribution(goal, ContributionKind.deposit, credited!, occurredOn, txId);
  });

  @override
  Future<Result<String>> withdraw(
    String goalId, {
    required String toAccountId,
    required int amountMinor,
    int? toAmountMinor,
    required String occurredOn,
    int? fxRateE8,
  }) => _run('goal.withdraw', () async {
    final goal = await _openGoal(goalId, occurredOn);
    final to = await _transferAccount(toAccountId);
    _checkAmount(amountMinor);
    _checkUpTo(amountMinor, goal.progressMinor, 'No puedes retirar más de lo ahorrado en la meta');
    final cross = to.currencyCode != goal.currencyCode;
    final txId = await _writeTransfer(
      goal: goal,
      fromAccountId: goal.accountId,
      fromCurrency: goal.currencyCode,
      toAccountId: to.id,
      amountMinor: amountMinor,
      toAmountMinor: cross ? toAmountMinor : null,
      occurredOn: occurredOn,
      fxRateE8: fxRateE8,
    );
    return _insertContribution(goal, ContributionKind.withdrawal, -amountMinor, occurredOn, txId);
  });

  @override
  Future<Result<String>> assign(String goalId, int amountMinor, String occurredOn) =>
      _run('goal.assign', () async {
        final goal = await _openGoal(goalId, occurredOn);
        _checkAmount(amountMinor);
        _checkUpTo(
          amountMinor,
          await _unassigned(goal.accountId),
          'No puedes asignar más de lo no asignado de la cuenta',
        );
        return _insertContribution(goal, ContributionKind.assign, amountMinor, occurredOn, null);
      });

  @override
  Future<Result<String>> release(String goalId, int amountMinor, String occurredOn) =>
      _run('goal.release', () async {
        final goal = await _openGoal(goalId, occurredOn);
        _checkAmount(amountMinor);
        _checkUpTo(
          amountMinor,
          goal.progressMinor,
          'No puedes liberar más de lo ahorrado en la meta',
        );
        return _insertContribution(goal, ContributionKind.release, -amountMinor, occurredOn, null);
      });

  @override
  Future<Result<void>> deleteContribution(String contributionId) =>
      _run('goal.deleteContribution', () async {
        final row = await (_db.select(
          _db.goalContributions,
        )..where((c) => c.id.equals(contributionId) & c.deletedAt.isNull())).getSingleOrNull();
        if (row == null) throw const _Rollback(NotFoundFailure());
        // Deleting a deposit/assign whose money already left the goal
        // (withdrawn or released) would push the progress below zero.
        if (row.amountMinor > 0) {
          final goal = await _loadGoal(row.goalId);
          if (goal != null && goal.progressMinor - row.amountMinor < 0) {
            throw const _Rollback(
              ValidationFailure({
                'amount': 'Ese dinero ya salió de la meta. Borra antes el retiro o la liberación',
              }),
            );
          }
        }
        final now = _clock.nowUtcMs();
        await (_db.update(_db.goalContributions)..where((c) => c.id.equals(contributionId))).write(
          GoalContributionsCompanion(
            deletedAt: Value(now),
            updatedAt: Value(now),
            syncState: const Value(1),
          ),
        );
        final txId = row.transactionId;
        if (txId != null) {
          await (_db.update(
            _db.transactions,
          )..where((t) => t.id.equals(txId) & t.deletedAt.isNull())).write(
            TransactionsCompanion(
              deletedAt: Value(now),
              updatedAt: Value(now),
              syncState: const Value(1),
            ),
          );
        }
        await _syncStatus(row.goalId, _today(), now);
      });

  // -------------------------------------------------------------- helpers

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

  String _today() => LocalDates.format(_clock.now());

  Future<SavingsGoalRow> _goalRow(String id) async {
    final row = await (_db.select(
      _db.savingsGoals,
    )..where((g) => g.id.equals(id) & g.deletedAt.isNull())).getSingleOrNull();
    if (row == null) throw const _Rollback(NotFoundFailure());
    return row;
  }

  /// A live, non-archived goal and a valid [occurredOn], not before the
  /// goal's start.
  Future<Goal> _openGoal(String id, String occurredOn) async {
    final goal = await _loadGoal(id);
    if (goal == null) throw const _Rollback(NotFoundFailure());
    if (goal.status == GoalStatus.archived) {
      throw const _Rollback(ValidationFailure({'status': 'La meta está archivada'}));
    }
    if (!_isDate(occurredOn)) {
      throw const _Rollback(ValidationFailure({'date': 'Fecha no válida'}));
    }
    if (occurredOn.compareTo(goal.startOn) < 0) {
      throw const _Rollback(
        ValidationFailure({'date': 'La fecha no puede ser anterior al inicio de la meta'}),
      );
    }
    return goal;
  }

  /// The other side of a deposit/withdrawal: live, not a hidden loan account.
  Future<AccountRow> _transferAccount(String id) async {
    final row = await (_db.select(
      _db.accounts,
    )..where((a) => a.id.equals(id) & a.deletedAt.isNull())).getSingleOrNull();
    if (row == null || _loanTypes.contains(row.type)) {
      throw const _Rollback(ValidationFailure({'account': 'Elige otra cuenta'}));
    }
    return row;
  }

  static void _checkAmount(int amountMinor) {
    if (amountMinor <= 0) throw const _Rollback(_amountPositive);
    if (amountMinor > kMaxAbsMinor) {
      throw const _Rollback(ValidationFailure({'amount': 'Monto fuera de rango'}));
    }
  }

  static void _checkUpTo(int amountMinor, int limitMinor, String message) {
    if (amountMinor > limitMinor) throw _Rollback(ValidationFailure({'amount': message}));
  }

  static bool _isDate(String value) {
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) return false;
    return LocalDates.format(LocalDates.parse(value)) == value;
  }

  /// Writes the linked transfer, reusing the transfer rules of the
  /// transaction repository. The source → base rate is [fxRateE8] or the
  /// last known one on/before [occurredOn].
  Future<String> _writeTransfer({
    required Goal goal,
    required String fromAccountId,
    required String fromCurrency,
    required String toAccountId,
    required int amountMinor,
    required int? toAmountMinor,
    required String occurredOn,
    required int? fxRateE8,
  }) async {
    final base = (await _db.select(_db.userSettings).getSingle()).baseCurrency;
    var rate = fxRateE8;
    if (fromCurrency == base) {
      rate = null;
    } else if (rate == null) {
      final known = await _txs.rateOnOrBefore(fromCurrency, base, occurredOn);
      if (known == null) throw const _Rollback(_missingRate);
      rate = known.rateE8;
    }
    final day = LocalDates.parse(occurredOn);
    final saved = await _txs.writeInCurrentTransaction(
      TransactionDraft(
        kind: TransactionKind.transfer,
        accountId: fromAccountId,
        toAccountId: toAccountId,
        amountMinor: amountMinor,
        toAmountMinor: toAmountMinor,
        fxRateE8: rate,
        occurredAt: DateTime(day.year, day.month, day.day, 12),
        description: goal.name,
      ),
    );
    return switch (saved) {
      Ok(:final value) => value,
      Err(:final failure) => throw _Rollback(failure),
    };
  }

  Future<String> _insertContribution(
    Goal goal,
    ContributionKind kind,
    int signedMinor,
    String occurredOn,
    String? transactionId,
  ) async {
    final now = _clock.nowUtcMs();
    final id = _ids.next();
    await _db
        .into(_db.goalContributions)
        .insert(
          GoalContributionsCompanion.insert(
            id: id,
            createdAt: now,
            updatedAt: now,
            goalId: goal.id,
            kind: kind.name,
            transactionId: Value(transactionId),
            amountMinor: signedMinor,
            occurredOn: occurredOn,
          ),
        );
    await _syncStatus(goal.id, occurredOn, now);
    return id;
  }

  Future<bool> _hasContributions(String goalId) async =>
      await (_db.select(_db.goalContributions)
            ..where((c) => c.goalId.equals(goalId) & c.deletedAt.isNull())
            ..limit(1))
          .getSingleOrNull() !=
      null;

  /// active ⇄ achieved from the progress; an archived goal is left alone.
  /// [on] is the achievement date when the goal reaches its target.
  Future<void> _syncStatus(String goalId, String on, int now) async {
    final goal = await _loadGoal(goalId);
    if (goal == null || goal.status == GoalStatus.archived) return;
    final reached = goal.progressMinor >= goal.targetMinor;
    if (reached && goal.status == GoalStatus.active) {
      await _writeStatus(goalId, GoalStatus.achieved, on, now);
    } else if (!reached && goal.status == GoalStatus.achieved) {
      await _writeStatus(goalId, GoalStatus.active, null, now);
    }
  }

  Future<void> _writeStatus(String goalId, GoalStatus status, String? achievedOn, int now) =>
      (_db.update(_db.savingsGoals)..where((g) => g.id.equals(goalId))).write(
        SavingsGoalsCompanion(
          status: Value(status.name),
          achievedOn: Value(achievedOn),
          updatedAt: Value(now),
          syncState: const Value(1),
        ),
      );

  static String? _blankToNull(String? value) {
    final v = value?.trim();
    return (v == null || v.isEmpty) ? null : v;
  }
}
