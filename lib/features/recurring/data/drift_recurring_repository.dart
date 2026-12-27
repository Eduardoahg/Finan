import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/repository_guard.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/money/currency.dart';
import '../../../core/notifications/notice_hub.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/deterministic_ids.dart';
import '../../../core/utils/generated_stamp.dart';
import '../../../core/utils/id_generator.dart';
import '../../counterparties/domain/counterparty.dart';
import '../../transactions/data/drift_transaction_repository.dart';
import '../../transactions/domain/transaction_entry.dart';
import '../../transactions/domain/transaction_validator.dart';
import '../domain/due_notice_builder.dart';
import '../domain/notice_environment.dart';
import '../domain/notice_policy.dart';
import '../domain/notification_scheduler.dart';
import '../domain/pending_occurrence.dart';
import '../domain/recurring_repository.dart';
import '../domain/recurring_rule.dart';
import '../domain/recurring_rule_validator.dart';
import '../domain/schedule.dart';
import 'notice_sync.dart';

/// Rates older than this (vs. the occurrence date) are not trusted.
const _maxRateAgeDays = 30;

/// Occurrences posted per rule per generator run.
const _maxPerRun = 60;

const _outOfOrder = ValidationFailure({'dueOn': 'Primero resuelve la ocurrencia anterior'});

/// Thrown inside a DB transaction to roll it back; never leaves this file.
class _Rollback implements Exception {
  const _Rollback(this.failure);
  final Failure failure;
}

sealed class _Outcome {
  const _Outcome();
}

final class _Posted extends _Outcome {
  const _Posted(this.id);
  final String id;
}

final class _AlreadyDone extends _Outcome {
  const _AlreadyDone();
}

final class _Blocked extends _Outcome {
  const _Blocked(this.reason);
  final PendingReason reason;
}

final class _Failed extends _Outcome {
  const _Failed(this.failure);
  final Failure failure;
}

class DriftRecurringRepository implements RecurringRepository {
  /// [noticeEnvironment] resolves privacy mode, texts and formatter at sync
  /// time. Without it no notices are scheduled.
  DriftRecurringRepository(
    this._db,
    this._clock,
    this._ids,
    this._txs,
    this._counterparties, {
    NotificationScheduler scheduler = const NoopNotificationScheduler(),
    NoticeHub? noticeHub,
    NoticeEnvironment Function()? noticeEnvironment,
  }) : _notices = NoticeSync(_db, _clock, noticeHub ?? NoticeHub(scheduler), noticeEnvironment);

  final AppDatabase _db;
  final Clock _clock;
  final IdGenerator _ids;
  final DriftTransactionRepository _txs;
  final CounterpartyRepository _counterparties;
  final NoticeSync _notices;

  /// [guardStorage] plus a notice sync after a successful mutation.
  Future<Result<T>> _guardSync<T>(String op, Future<Result<T>> Function() body) async {
    final result = await guardStorage(op, body);
    if (result is Ok<T>) await _notices.sync(_openItems, _dueNoticeRules);
    return result;
  }

  @override
  Future<void> syncNotices() => _notices.sync(_openItems, _dueNoticeRules);

  /// Open inbox items paired with their live rules.
  Future<List<(PendingOccurrence, RecurringRule)>> _openItems() async {
    final n = _db.recurringPendingNotices;
    final rows =
        await (_db.select(n)
              ..where((x) => x.resolvedAt.isNull())
              ..orderBy([(x) => OrderingTerm.asc(x.enteredOn), (x) => OrderingTerm.asc(x.dueOn)]))
            .get();
    final out = <(PendingOccurrence, RecurringRule)>[];
    for (final row in rows) {
      final rule = await getById(row.ruleId);
      if (rule != null) out.add((_mapNotice(row), rule));
    }
    return out;
  }

  /// Rules that get a notice on their due date, each with the first date that
  /// still needs one: the next unresolved occurrence, and not before today.
  ///
  /// An occurrence the rule posted by itself today keeps its notice, even if
  /// it was the last one: its time may still be ahead.
  Future<List<DueNoticeRule>> _dueNoticeRules() async {
    final today = _today;
    final rows = await (_rulesQuery()..where(_db.recurringRules.status.equals('paused').not()))
        .get();
    final t = _db.transactions;
    final postedToday =
        await (_db.selectOnly(t, distinct: true)
              ..addColumns([t.recurringRuleId])
              ..where(
                t.recurringRuleId.isNotNull() &
                    t.recurringDueOn.equals(today) &
                    t.origin.equals(TransactionOrigin.recurring.name) &
                    t.deletedAt.isNull(),
              ))
            .map((r) => r.read(t.recurringRuleId))
            .get();
    final out = <DueNoticeRule>[];
    for (final row in rows) {
      final rule = _mapJoined(row);
      final next = rule.nextDueOn;
      if (rule.mode == RecurringMode.autoPost && postedToday.contains(rule.id)) {
        out.add((rule: rule, from: today));
      } else if (next != null) {
        out.add((rule: rule, from: next.compareTo(today) < 0 ? today : next));
      }
    }
    return out;
  }

  String get _today => LocalDates.format(_clock.now());

  // ---------------------------------------------------------------- reads

  JoinedSelectStatement<HasResultSet, dynamic> _rulesQuery() {
    final r = _db.recurringRules;
    final c = _db.counterparties;
    return _db.select(r).join([leftOuterJoin(c, c.id.equalsExp(r.counterpartyId))])
      ..where(r.deletedAt.isNull());
  }

  RecurringRule _mapJoined(TypedResult row) =>
      _map(row.readTable(_db.recurringRules), row.readTableOrNull(_db.counterparties)?.name);

  @override
  Stream<List<RecurringRule>> watchRules() =>
      (_rulesQuery()..orderBy([
            OrderingTerm.asc(_db.recurringRules.name),
            OrderingTerm.asc(_db.recurringRules.id),
          ]))
          .watch()
          .map((rows) => [for (final r in rows) _mapJoined(r)]);

  @override
  Future<RecurringRule?> getById(String id) async {
    final row = await (_rulesQuery()..where(_db.recurringRules.id.equals(id))).getSingleOrNull();
    return row == null ? null : _mapJoined(row);
  }

  @override
  Stream<List<PendingOccurrence>> watchPending() => _watchNotices((n) => n.resolvedAt.isNull());

  @override
  Stream<List<PendingOccurrence>> watchAutoSkipped() =>
      _watchNotices((n) => n.resolution.equals('expired'));

  Stream<List<PendingOccurrence>> _watchNotices(
    Expression<bool> Function($RecurringPendingNoticesTable) where,
  ) {
    final n = _db.recurringPendingNotices;
    return (_db.select(n)
          ..where(where)
          ..orderBy([(x) => OrderingTerm.asc(x.enteredOn), (x) => OrderingTerm.asc(x.dueOn)]))
        .watch()
        .map((rows) => [for (final r in rows) _mapNotice(r)]);
  }

  // --------------------------------------------------------------- writes

  @override
  Future<Result<RecurringRule>> save(RecurringRuleDraft draft) => _guardSync(
    'recurring.save',
    () => _db.transaction(() async {
      final prepared = await _prepare(draft);
      if (prepared is Err<_Prepared>) return Err(prepared.failure);
      final p = (prepared as Ok<_Prepared>).value;

      final id = draft.id;
      RecurringRuleRow? existing;
      if (id != null) {
        existing = await (_db.select(
          _db.recurringRules,
        )..where((r) => r.id.equals(id) & r.deletedAt.isNull())).getSingleOrNull();
        if (existing == null) return const Err(NotFoundFailure());
      }

      final schedule = p.draft.schedule;
      final last = id == null ? null : await _lastResolved(id);
      final next = last == null
          ? Schedule.firstOnOrAfter(schedule, schedule.startOn)
          : Schedule.firstAfter(schedule, last);
      final status = next == null
          ? RecurringStatus.ended
          : (existing?.status == 'paused' ? RecurringStatus.paused : RecurringStatus.active);

      final now = _clock.nowUtcMs();
      final companion = _companion(p, next, status, existing?.occurrenceCount ?? 0, now);
      final String ruleId;
      if (existing == null) {
        ruleId = _ids.next();
        await _db
            .into(_db.recurringRules)
            .insert(companion.copyWith(id: Value(ruleId), createdAt: Value(now)));
      } else {
        ruleId = existing.id;
        await (_db.update(_db.recurringRules)..where((r) => r.id.equals(ruleId))).write(companion);
      }
      if (existing != null) await _closeOffSchedule(ruleId, schedule);
      return _loadOrFail(ruleId);
    }),
  );

  @override
  Future<Result<RecurringRule>> createFromTransaction(
    String transactionId,
    RecurringRuleDraft draft,
  ) => _guardSync(
    'recurring.createFromTransaction',
    () => _db.transaction(() async {
      final t = _db.transactions;
      final tx = await (_db.select(
        t,
      )..where((x) => x.id.equals(transactionId) & x.deletedAt.isNull())).getSingleOrNull();
      if (tx == null) return const Err(NotFoundFailure());
      if (tx.recurringRuleId != null) {
        return const Err(ValidationFailure({'transaction': 'Este movimiento ya es recurrente'}));
      }
      if (tx.loanId != null) {
        return const Err(ValidationFailure({'loan': 'Este movimiento pertenece a un préstamo'}));
      }

      final prepared = await _prepare(
        draft.copyWith(id: null, schedule: draft.schedule.copyWith(startOn: tx.occurredOn)),
      );
      if (prepared is Err<_Prepared>) return Err(prepared.failure);
      final p = (prepared as Ok<_Prepared>).value;

      final schedule = p.draft.schedule;
      final next = Schedule.firstAfter(schedule, tx.occurredOn);
      final now = _clock.nowUtcMs();
      final ruleId = _ids.next();
      await _db
          .into(_db.recurringRules)
          .insert(
            _companion(
              p,
              next,
              next == null ? RecurringStatus.ended : RecurringStatus.active,
              1,
              now,
            ).copyWith(id: Value(ruleId), createdAt: Value(now)),
          );
      await (_db.update(t)..where((x) => x.id.equals(transactionId))).write(
        TransactionsCompanion(
          recurringRuleId: Value(ruleId),
          recurringDueOn: Value(tx.occurredOn),
          updatedAt: Value(now),
          syncState: const Value(1),
        ),
      );
      return _loadOrFail(ruleId);
    }),
  );

  @override
  Future<Result<void>> pause(String id) => _guardSync('recurring.pause', () async {
    await (_db.update(_db.recurringRules)
          ..where((r) => r.id.equals(id) & r.deletedAt.isNull() & r.status.equals('active')))
        .write(_statusUpdate('paused'));
    return const Ok(null);
  });

  @override
  Future<Result<void>> resume(String id) => _guardSync(
    'recurring.resume',
    () => _db.transaction(() async {
      final row =
          await (_db.select(_db.recurringRules)
                ..where((r) => r.id.equals(id) & r.deletedAt.isNull() & r.status.equals('paused')))
              .getSingleOrNull();
      if (row == null) return const Ok(null);
      await (_db.update(
        _db.recurringRules,
      )..where((r) => r.id.equals(id))).write(_statusUpdate('active'));

      final due = row.nextDueOn;
      if (due != null) {
        final today = _today;
        final rule = _map(row, null);
        for (final d in Schedule.between(rule.schedule, from: due, to: today)) {
          await _insertNotice(id, d, today, PendingReason.paused);
        }
      }
      return const Ok(null);
    }),
  );

  RecurringRulesCompanion _statusUpdate(String status) => RecurringRulesCompanion(
    status: Value(status),
    updatedAt: Value(_clock.nowUtcMs()),
    syncState: const Value(1),
  );

  @override
  Future<Result<void>> delete(String id) => _guardSync(
    'recurring.delete',
    () => _db.transaction(() async {
      final now = _clock.nowUtcMs();
      final count =
          await (_db.update(
            _db.recurringRules,
          )..where((r) => r.id.equals(id) & r.deletedAt.isNull())).write(
            RecurringRulesCompanion(
              deletedAt: Value(now),
              updatedAt: Value(now),
              syncState: const Value(1),
            ),
          );
      if (count == 0) return const Err(NotFoundFailure());
      await (_db.update(
        _db.recurringPendingNotices,
      )..where((n) => n.ruleId.equals(id) & n.resolvedAt.isNull())).write(
        RecurringPendingNoticesCompanion(
          resolvedAt: Value(now),
          resolution: const Value('skipped'),
        ),
      );
      return const Ok(null);
    }),
  );

  // ------------------------------------------------------ occurrences

  @override
  Future<Result<String>> post(String ruleId, String dueOn, {TransactionDraft? edited}) =>
      _guardSync('recurring.post', () async {
        final outcome = await _tryPost(ruleId, dueOn, edited: edited, byUser: true);
        return switch (outcome) {
          _Posted(:final id) => Ok(id),
          _AlreadyDone() => const Ok(''),
          _Blocked(:final reason) => Err(
            ValidationFailure({_fieldFor(reason): _messageFor(reason)}),
          ),
          _Failed(:final failure) => Err(failure),
        };
      });

  @override
  Future<Result<void>> skip(String ruleId, String dueOn) => _guardSync('recurring.skip', () async {
    final done = await _resolveWithoutPosting(ruleId, dueOn, 'skipped', byUser: true);
    return done ? const Ok(null) : const Err(_outOfOrder);
  });

  /// One transaction: reread the rule, insert the movement, advance the
  /// rule and close the inbox item. A UNIQUE violation on the occurrence
  /// index means it already exists (even if deleted): advance without
  /// inserting.
  ///
  /// Without [byUser] (the generator) what is written loses to anything the
  /// user did on another device: see [GeneratedStamp].
  Future<_Outcome> _tryPost(
    String ruleId,
    String dueOn, {
    TransactionDraft? edited,
    required bool byUser,
  }) async {
    try {
      return await _db.transaction<_Outcome>(() async {
        final rule = await getById(ruleId);
        if (rule == null) return const _Failed(NotFoundFailure());
        final head = rule.nextDueOn;
        if (head == null || dueOn.compareTo(head) < 0) {
          await _closeNotice(ruleId, dueOn, 'skipped');
          return const _AlreadyDone();
        }
        if (dueOn != head) return const _Failed(_outOfOrder);

        final TransactionDraft draft;
        if (edited != null) {
          draft = edited.copyWith(
            id: DeterministicIds.occurrence(ruleId, dueOn),
            origin: TransactionOrigin.recurring,
            recurringRuleId: ruleId,
            recurringDueOn: dueOn,
          );
        } else {
          final built = await _build(rule, dueOn);
          final reason = built.blocked;
          if (reason != null) return _Blocked(reason);
          draft = built.draft!;
        }

        // The row may already be here (it arrived via sync): it counts as
        // posted, and the rule moves past it without a second insert.
        final existingId = draft.id;
        if (existingId != null &&
            await (_db.select(
                  _db.transactions,
                )..where((t) => t.id.equals(existingId))).getSingleOrNull() !=
                null) {
          await _advance(rule, dueOn, 'posted', byUser: byUser);
          return const _AlreadyDone();
        }

        final saved = await _txs.writeInCurrentTransaction(
          draft,
          generatedStamp: byUser
              ? null
              : GeneratedStamp.of(dueOn: dueOn, sourceUpdatedAt: await _ruleUpdatedAt(ruleId)),
        );
        switch (saved) {
          case Err(:final failure):
            throw _Rollback(failure);
          case Ok(:final value):
            await _advance(rule, dueOn, 'posted', byUser: byUser);
            return _Posted(value);
        }
      });
    } on _Rollback catch (e) {
      final failure = e.failure;
      if (failure is ValidationFailure && edited == null) {
        return _Blocked(PendingReason.fromValidation(failure.fieldErrors));
      }
      return _Failed(failure);
    } on Object catch (error) {
      if (!_isUniqueViolation(error)) rethrow;
      await _resolveWithoutPosting(ruleId, dueOn, 'posted', byUser: byUser);
      return const _AlreadyDone();
    }
  }

  /// Advances the rule past [dueOn] without inserting a movement. Also used
  /// for the duplicate case. If the rule no longer waits on [dueOn], only the
  /// stale inbox item is closed. Returns false, writing nothing, when
  /// [dueOn] is later than the rule's next occurrence: occurrences resolve
  /// in chronological order.
  Future<bool> _resolveWithoutPosting(
    String ruleId,
    String dueOn,
    String resolution, {
    required bool byUser,
  }) => _db.transaction(() async {
    final rule = await getById(ruleId);
    final head = rule?.nextDueOn;
    if (rule != null && head != null && dueOn.compareTo(head) > 0) return false;
    if (rule != null && head == dueOn) {
      await _advance(rule, dueOn, resolution, byUser: byUser);
    } else {
      await _closeNotice(ruleId, dueOn, resolution);
    }
    return true;
  });

  /// After a calendar edit, closes open items whose date is no longer an
  /// occurrence of the rule.
  Future<void> _closeOffSchedule(String ruleId, RecurringSchedule schedule) async {
    final open = await (_db.select(
      _db.recurringPendingNotices,
    )..where((n) => n.ruleId.equals(ruleId) & n.resolvedAt.isNull())).get();
    for (final item in open) {
      if (Schedule.firstOnOrAfter(schedule, item.dueOn) != item.dueOn) {
        await _closeNotice(ruleId, item.dueOn, 'skipped');
      }
    }
  }

  Future<int> _ruleUpdatedAt(String id) async =>
      (await (_db.select(_db.recurringRules)..where((r) => r.id.equals(id))).getSingle()).updatedAt;

  Future<void> _advance(
    RecurringRule rule,
    String dueOn,
    String resolution, {
    required bool byUser,
  }) async {
    final next = Schedule.firstAfter(rule.schedule, dueOn);
    final int stamp;
    if (byUser) {
      stamp = _clock.nowUtcMs();
    } else {
      stamp = GeneratedStamp.after(await _ruleUpdatedAt(rule.id));
      _clock.observe(stamp);
    }
    await (_db.update(_db.recurringRules)..where((r) => r.id.equals(rule.id))).write(
      RecurringRulesCompanion(
        occurrenceCount: Value(rule.occurrenceCount + 1),
        nextDueOn: Value(next),
        status: next == null ? const Value('ended') : const Value.absent(),
        updatedAt: Value(stamp),
        syncState: const Value(1),
      ),
    );
    await _closeNotice(rule.id, dueOn, resolution);
  }

  Future<void> _closeNotice(String ruleId, String dueOn, String resolution) =>
      (_db.update(_db.recurringPendingNotices)
            ..where((n) => n.ruleId.equals(ruleId) & n.dueOn.equals(dueOn) & n.resolvedAt.isNull()))
          .write(
            RecurringPendingNoticesCompanion(
              resolvedAt: Value(_clock.nowUtcMs()),
              resolution: Value(resolution),
            ),
          );

  Future<void> _insertNotice(String ruleId, String dueOn, String enteredOn, PendingReason reason) =>
      _db
          .into(_db.recurringPendingNotices)
          .insert(
            RecurringPendingNoticesCompanion.insert(
              ruleId: ruleId,
              dueOn: dueOn,
              enteredOn: enteredOn,
              reason: reason.name,
            ),
            mode: InsertMode.insertOrIgnore,
          );

  /// Checks the state of the world for one occurrence, in the order of the
  /// spec, and builds the movement when nothing blocks it.
  Future<({TransactionDraft? draft, PendingReason? blocked})> _build(
    RecurringRule rule,
    String dueOn,
  ) async {
    Future<AccountRow?> account(String id) =>
        (_db.select(_db.accounts)..where((a) => a.id.equals(id))).getSingleOrNull();

    final from = await account(rule.accountId);
    final toId = rule.toAccountId;
    final to = toId == null ? null : await account(toId);
    if (from == null ||
        from.deletedAt != null ||
        (toId != null && (to == null || to.deletedAt != null))) {
      return (draft: null, blocked: PendingReason.accountMissing);
    }
    if (from.isArchived || (to?.isArchived ?? false)) {
      return (draft: null, blocked: PendingReason.accountArchived);
    }

    final categoryId = rule.categoryId;
    if (categoryId != null) {
      final category = await (_db.select(
        _db.categories,
      )..where((c) => c.id.equals(categoryId))).getSingleOrNull();
      if (category == null || category.deletedAt != null) {
        return (draft: null, blocked: PendingReason.categoryMissing);
      }
    }

    if (from.currencyCode != rule.currencyCode) {
      return (draft: null, blocked: PendingReason.currencyMismatch);
    }

    int? rateE8;
    final base = (await _db.select(_db.userSettings).getSingle()).baseCurrency;
    if (rule.currencyCode != base) {
      final rate = await _txs.rateOnOrBefore(rule.currencyCode, base, dueOn);
      if (rate == null) return (draft: null, blocked: PendingReason.missingRate);
      if (rate.effectiveOn.compareTo(_daysBefore(dueOn, _maxRateAgeDays)) < 0) {
        return (draft: null, blocked: PendingReason.staleRate);
      }
      rateE8 = rate.rateE8;
    }

    if (to != null && to.currencyCode != from.currencyCode && rule.toAmountMinor == null) {
      return (draft: null, blocked: PendingReason.missingToAmount);
    }

    final d = LocalDates.parse(dueOn);
    return (
      draft: TransactionDraft(
        kind: rule.kind,
        accountId: rule.accountId,
        amountMinor: rule.amountMinor,
        occurredAt: DateTime(d.year, d.month, d.day, 12),
        toAccountId: rule.toAccountId,
        toAmountMinor: rule.toAmountMinor,
        fxRateE8: rateE8,
        categoryId: rule.categoryId,
        incomeSourceId: rule.incomeSourceId,
        counterpartyName: rule.counterpartyName,
        paymentMethod: rule.paymentMethod,
        description: rule.description.isEmpty ? rule.name : rule.description,
        note: rule.note,
        origin: TransactionOrigin.recurring,
        recurringRuleId: rule.id,
        recurringDueOn: dueOn,
        // Two devices that generate the same occurrence write the same row.
        id: DeterministicIds.occurrence(rule.id, dueOn),
      ),
      blocked: null,
    );
  }

  String _daysBefore(String date, int days) {
    final d = LocalDates.parse(date);
    return LocalDates.format(DateTime(d.year, d.month, d.day - days));
  }

  // ------------------------------------------------------------ generator

  @override
  Future<GeneratorReport> runGenerator() async {
    var posted = 0;
    var blocked = 0;
    var expired = 0;
    try {
      final today = _today;
      final r = _db.recurringRules;
      final ids =
          await (_db.selectOnly(r)
                ..addColumns([r.id])
                ..where(
                  r.deletedAt.isNull() &
                      r.status.equals('active') &
                      r.nextDueOn.isNotNull() &
                      r.nextDueOn.isSmallerOrEqualValue(today),
                ))
              .map((row) => row.read(r.id)!)
              .get();
      for (final id in ids) {
        // One unreadable rule must not stop the others.
        try {
          final result = await _processRule(id, today);
          posted += result.posted;
          blocked += result.blocked;
        } on Object catch (error, stackTrace) {
          AppLogger.error('Recurring rule failed', error, stackTrace);
        }
      }
      expired = await _expireNotices();
      await _notices.updateSent();
      await _notices.sync(_openItems, _dueNoticeRules);
    } on Object catch (error, stackTrace) {
      AppLogger.error('Recurring generator failed', error, stackTrace);
    }
    AppLogger.info('Recurring generator: posted=$posted blocked=$blocked expired=$expired');
    return (posted: posted, blocked: blocked, expired: expired);
  }

  Future<({int posted, int blocked})> _processRule(String id, String today) async {
    var posted = 0;
    for (var i = 0; i < _maxPerRun; i++) {
      final rule = await getById(id);
      final dueOn = rule?.nextDueOn;
      if (rule == null ||
          rule.status != RecurringStatus.active ||
          dueOn == null ||
          dueOn.compareTo(today) > 0) {
        break;
      }
      if (rule.mode == RecurringMode.ask) {
        await _parkAll(rule, today);
        break;
      }
      final open = await _openNotice(id, dueOn);
      if (open?.reason == PendingReason.paused.name) break;

      final outcome = await _tryPost(id, dueOn, byUser: false);
      switch (outcome) {
        case _Posted():
          posted++;
        case _AlreadyDone():
          break;
        case _Blocked(:final reason):
          await _park(id, dueOn, reason, today);
          return (posted: posted, blocked: 1);
        case _Failed(:final failure):
          AppLogger.warning('Recurring occurrence failed: ${failure.runtimeType}');
          return (posted: posted, blocked: 0);
      }
    }
    return (posted: posted, blocked: 0);
  }

  Future<RecurringPendingNoticeRow?> _openNotice(String ruleId, String dueOn) =>
      (_db.select(_db.recurringPendingNotices)
            ..where((n) => n.ruleId.equals(ruleId) & n.dueOn.equals(dueOn) & n.resolvedAt.isNull()))
          .getSingleOrNull();

  /// Parks a blocked occurrence: one item per `(rule, dueOn)`; later runs
  /// only refresh its reason.
  Future<void> _park(String ruleId, String dueOn, PendingReason reason, String today) =>
      _db.transaction(() async {
        final rule = await getById(ruleId);
        if (rule == null || rule.nextDueOn != dueOn) return;
        await _insertNotice(ruleId, dueOn, today, reason);
        await (_db.update(_db.recurringPendingNotices)..where(
              (n) =>
                  n.ruleId.equals(ruleId) &
                  n.dueOn.equals(dueOn) &
                  n.resolvedAt.isNull() &
                  n.reason.equals(PendingReason.paused.name).not() &
                  n.reason.equals(reason.name).not(),
            ))
            .write(RecurringPendingNoticesCompanion(reason: Value(reason.name)));
      });

  /// `ask` rules: every due occurrence waits for the user.
  Future<void> _parkAll(RecurringRule rule, String today) => _db.transaction(() async {
    final due = rule.nextDueOn;
    if (due == null) return;
    for (final d in Schedule.between(rule.schedule, from: due, to: today)) {
      await _insertNotice(rule.id, d, today, PendingReason.awaitingConfirmation);
    }
  });

  Future<int> _expireNotices() async {
    final now = _clock.now();
    final n = _db.recurringPendingNotices;
    final open =
        await (_db.select(n)
              ..where((x) => x.resolvedAt.isNull())
              ..orderBy([(x) => OrderingTerm.asc(x.dueOn)]))
            .get();
    var count = 0;
    for (final item in open) {
      if (!NoticePolicy.isExpired(item.enteredOn, now)) continue;
      if (await _resolveWithoutPosting(item.ruleId, item.dueOn, 'expired', byUser: false)) {
        count++;
      }
    }
    return count;
  }

  // -------------------------------------------------------------- helpers

  Future<Result<RecurringRule>> _loadOrFail(String id) async {
    final rule = await getById(id);
    return rule == null ? const Err(NotFoundFailure()) : Ok(rule);
  }

  /// Last occurrence already settled (posted, skipped or expired), if any.
  /// Deleted movements still count: their occurrence is never recreated.
  Future<String?> _lastResolved(String ruleId) async {
    final t = _db.transactions;
    final maxTx = t.recurringDueOn.max();
    final fromTx =
        await (_db.selectOnly(t)
              ..addColumns([maxTx])
              ..where(t.recurringRuleId.equals(ruleId)))
            .map((r) => r.read(maxTx))
            .getSingle();
    final n = _db.recurringPendingNotices;
    final maxNotice = n.dueOn.max();
    final fromNotice =
        await (_db.selectOnly(n)
              ..addColumns([maxNotice])
              ..where(n.ruleId.equals(ruleId) & n.resolution.isNotNull()))
            .map((r) => r.read(maxNotice))
            .getSingle();
    if (fromTx == null) return fromNotice;
    if (fromNotice == null) return fromTx;
    return fromTx.compareTo(fromNotice) >= 0 ? fromTx : fromNotice;
  }

  Future<Result<_Prepared>> _prepare(RecurringRuleDraft input) async {
    final accountRows = await (_db.select(_db.accounts)..where((a) => a.deletedAt.isNull())).get();
    final accounts = <String, AccountFacts>{
      for (final a in accountRows) a.id: (currencyCode: a.currencyCode, isArchived: a.isArchived),
    };
    final note = input.note?.trim();
    final isTransfer = input.kind == TransactionKind.transfer;
    final counterparty = input.counterpartyName?.trim();
    final d = input.copyWith(
      name: input.name.trim(),
      description: input.description.trim(),
      note: (note == null || note.isEmpty) ? null : note,
      incomeSourceId: input.kind == TransactionKind.income ? input.incomeSourceId : null,
      paymentMethod: input.kind == TransactionKind.expense ? input.paymentMethod : null,
      toAmountMinor: isTransfer ? input.toAmountMinor : null,
      counterpartyName: (isTransfer || counterparty == null || counterparty.isEmpty)
          ? null
          : counterparty,
    );
    final errors = RecurringRuleValidator.validate(d, accounts: accounts);
    if (errors.isNotEmpty) return Err(ValidationFailure(errors));

    var counterpartyId = isTransfer ? null : d.counterpartyId;
    final name = d.counterpartyName;
    if (name != null) {
      counterpartyId = await _counterparties.findOrCreate(
        name,
        d.kind == TransactionKind.income ? CounterpartyType.payer : CounterpartyType.merchant,
      );
    }
    return Ok((
      draft: d,
      currency: Currency.of(accounts[d.accountId]!.currencyCode).code,
      counterpartyId: counterpartyId,
    ));
  }

  RecurringRulesCompanion _companion(
    _Prepared p,
    String? next,
    RecurringStatus status,
    int occurrenceCount,
    int now,
  ) {
    final d = p.draft;
    final s = d.schedule;
    return RecurringRulesCompanion(
      name: Value(d.name),
      kind: Value(d.kind.name),
      accountId: Value(d.accountId),
      toAccountId: Value(d.toAccountId),
      amountMinor: Value(d.amountMinor),
      currencyCode: Value(p.currency),
      toAmountMinor: Value(d.toAmountMinor),
      categoryId: Value(d.categoryId),
      incomeSourceId: Value(d.incomeSourceId),
      counterpartyId: Value(p.counterpartyId),
      paymentMethod: Value(d.paymentMethod?.name),
      description: Value(d.description),
      note: Value(d.note),
      frequency: Value(s.frequency.name),
      interval: Value(s.interval),
      byMonthDay: Value(s.byMonthDay),
      startOn: Value(s.startOn),
      endOn: Value(s.endOn),
      maxOccurrences: Value(s.maxOccurrences),
      occurrenceCount: Value(occurrenceCount),
      nextDueOn: Value(next),
      mode: Value(d.mode.name),
      noticeMinute: Value(d.noticeMinute),
      status: Value(status.name),
      updatedAt: Value(now),
      syncState: const Value(1),
    );
  }

  RecurringRule _map(RecurringRuleRow r, String? counterpartyName) => RecurringRule(
    id: r.id,
    name: r.name,
    kind: TransactionKind.values.byName(r.kind),
    accountId: r.accountId,
    toAccountId: r.toAccountId,
    amountMinor: r.amountMinor,
    currencyCode: r.currencyCode,
    toAmountMinor: r.toAmountMinor,
    categoryId: r.categoryId,
    incomeSourceId: r.incomeSourceId,
    counterpartyId: r.counterpartyId,
    counterpartyName: counterpartyName,
    paymentMethod: r.paymentMethod == null ? null : PaymentMethod.values.byName(r.paymentMethod!),
    description: r.description,
    note: r.note,
    schedule: RecurringSchedule(
      frequency: RecurrenceFrequency.values.byName(r.frequency),
      interval: r.interval,
      byMonthDay: r.byMonthDay,
      startOn: r.startOn,
      endOn: r.endOn,
      maxOccurrences: r.maxOccurrences,
    ),
    occurrenceCount: r.occurrenceCount,
    nextDueOn: r.nextDueOn,
    mode: RecurringMode.values.byName(r.mode),
    status: RecurringStatus.values.byName(r.status),
    noticeMinute: r.noticeMinute,
  );

  PendingOccurrence _mapNotice(RecurringPendingNoticeRow r) => PendingOccurrence(
    ruleId: r.ruleId,
    dueOn: r.dueOn,
    enteredOn: r.enteredOn,
    reason: PendingReason.values.asNameMap()[r.reason] ?? PendingReason.invalid,
    noticesSent: r.noticesSent,
  );

  String _fieldFor(PendingReason r) => switch (r) {
    PendingReason.missingRate || PendingReason.staleRate => 'fxRate',
    PendingReason.missingToAmount => 'toAmount',
    PendingReason.categoryMissing => 'categoryId',
    PendingReason.currencyMismatch => 'currency',
    _ => 'account',
  };

  String _messageFor(PendingReason r) => switch (r) {
    PendingReason.missingRate => 'Falta la tasa de cambio',
    PendingReason.staleRate => 'La tasa de cambio está desactualizada',
    PendingReason.missingToAmount => 'Indica el monto recibido',
    PendingReason.accountArchived => 'La cuenta está archivada',
    PendingReason.categoryMissing => 'La categoría ya no existe',
    PendingReason.currencyMismatch => 'La moneda de la cuenta cambió',
    PendingReason.invalid => 'Revisa los datos del movimiento',
    _ => 'La cuenta ya no existe',
  };
}

typedef _Prepared = ({RecurringRuleDraft draft, String currency, String? counterpartyId});

/// True when [error] is SQLite's UNIQUE constraint failure. Matches on the
/// message instead of `SqliteException` so it also works on Web, where the
/// error may arrive wrapped or re-created by the worker protocol and
/// `package:drift/native.dart` (dart:ffi) cannot be imported.
bool _isUniqueViolation(Object error) => error.toString().contains('UNIQUE constraint failed');
