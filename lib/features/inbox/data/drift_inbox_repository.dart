import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/repository_guard.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/id_generator.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/domain/account_repository.dart';
import '../../settings/domain/app_settings.dart';
import '../../transactions/domain/transaction_entry.dart';
import '../../transactions/domain/transaction_repository.dart';
import '../domain/draft_builder.dart';
import '../domain/inbox_repository.dart';
import '../domain/pending_draft.dart';
import '../domain/pending_item.dart';
import '../domain/readers/alert_reader.dart';

class DriftInboxRepository implements InboxRepository {
  DriftInboxRepository(
    this._db,
    this._clock,
    this._ids,
    this._transactions,
    this._accounts,
    this._settings,
  );

  final AppDatabase _db;
  final Clock _clock;
  final IdGenerator _ids;
  final TransactionRepository _transactions;
  final AccountRepository _accounts;
  final SettingsRepository _settings;

  static const _retention = Duration(days: 30);
  static final _sha256 = Sha256();

  // ---------------------------------------------------------------- reads

  @override
  Stream<List<PendingItem>> watchPending() => _db
      .customSelect(
        "SELECT * FROM pending_items WHERE status = 'pending' ORDER BY created_at DESC, id",
        readsFrom: {_db.pendingItems, _db.accounts, _db.userSettings},
      )
      .watch()
      .asyncMap((rows) async {
        final accounts = await _activeAccounts();
        final base = (await _settings.get()).baseCurrency;
        return [for (final row in rows) _toItem(_db.pendingItems.map(row.data), accounts, base)];
      });

  @override
  Stream<int> watchPendingCount() => _db
      .customSelect(
        "SELECT COUNT(*) AS n FROM pending_items WHERE status = 'pending'",
        readsFrom: {_db.pendingItems},
      )
      .watchSingle()
      .map((row) => row.read<int>('n'));

  PendingItem _toItem(PendingItemRow row, List<Account> accounts, String base) {
    final raw = row.rawText;
    final draft = raw != null ? null : PendingDraftCodec.decode(row.payloadJson);
    return PendingItem(
      id: row.id,
      source: PendingSource.values.byName(row.source),
      draft: draft,
      status: PendingStatus.values.byName(row.status),
      createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt, isUtc: true).toLocal(),
      issues: raw != null
          ? const [PendingIssue.unreadable]
          : DraftBuilder.issuesOf(draft, accounts: accounts, baseCurrency: base),
      rawText: raw,
      sourceLabel: row.sourceLabel,
    );
  }

  Future<List<Account>> _activeAccounts() async {
    final list = await _accounts.watchAccounts().first;
    return [for (final a in list) a.account];
  }

  // ---------------------------------------------------------------- paste

  @override
  Future<Result<PasteOutcome>> addFromPaste(String text) => guardStorage('inbox.paste', () async {
    final base = (await _settings.get()).baseCurrency;
    final alert = AlertReaders.read(text, baseCurrency: base);
    if (alert == null) return const Ok(NoAmount());

    final refHash = await _hash(
      AlertReaders.normalize(text).replaceAll(RegExp(r'\s+'), ' ').trim().toLowerCase(),
    );
    if (await _pendingWithRef(refHash)) return const Ok(AlreadyPasted());

    final accounts = await _activeAccounts();
    var draft = DraftBuilder.build(
      alert,
      accounts: accounts,
      todayIso: LocalDates.format(_clock.now()),
    );
    final dedupe = await _hash(
      '${draft.accountId}|${draft.occurredOn}|${draft.amountMinor}|${draft.currencyCode}|${draft.kind.name}',
    );
    if (await _looksDuplicated(draft, dedupe)) draft = draft.copyWith(possibleDuplicate: true);

    final id = _ids.next();
    try {
      await _db
          .into(_db.pendingItems)
          .insert(
            PendingItemsCompanion.insert(
              id: id,
              source: PendingSource.paste.name,
              payloadJson: PendingDraftCodec.encode(draft),
              confidenceBp: draft.confidenceBp,
              dedupeHash: dedupe,
              sourceRefHash: Value(refHash),
              createdAt: _clock.nowUtcMs(),
            ),
          );
    } on Object catch (e) {
      // Same text pasted concurrently: the partial unique index caught it.
      // Matched on the message so it also works on Web (no dart:ffi there).
      if (e.toString().contains('UNIQUE constraint failed')) return const Ok(AlreadyPasted());
      rethrow;
    }
    return Ok(Added(id));
  });

  Future<bool> _pendingWithRef(String refHash) async {
    final row =
        await (_db.select(_db.pendingItems)
              ..where((p) => p.sourceRefHash.equals(refHash) & p.status.equals('pending'))
              ..limit(1))
            .getSingleOrNull();
    return row != null;
  }

  Future<bool> _looksDuplicated(PendingDraft draft, String dedupe) async {
    final pending =
        await (_db.select(_db.pendingItems)
              ..where((p) => p.dedupeHash.equals(dedupe) & p.status.equals('pending'))
              ..limit(1))
            .getSingleOrNull();
    if (pending != null) return true;
    final accountId = draft.accountId;
    if (accountId == null) return false;
    final kind = DraftBuilder.toTransactionDraft(draft, pendingId: '').kind;
    final tx =
        await (_db.select(_db.transactions)
              ..where(
                (t) =>
                    t.accountId.equals(accountId) &
                    t.occurredOn.equals(draft.occurredOn) &
                    t.amountMinor.equals(draft.amountMinor) &
                    t.kind.equals(kind.name) &
                    t.deletedAt.isNull(),
              )
              ..limit(1))
            .getSingleOrNull();
    return tx != null;
  }

  Future<String> _hash(String text) async {
    final hash = await _sha256.hash(utf8.encode(text));
    return hash.bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  // ------------------------------------------------------------- decisions

  @override
  Future<Result<String>> approve(String id, {TransactionDraft? edited}) =>
      guardStorage('inbox.approve', () => _approve(id, edited: edited));

  Future<Result<String>> _approve(String id, {TransactionDraft? edited}) async {
    final row = await (_db.select(
      _db.pendingItems,
    )..where((p) => p.id.equals(id))).getSingleOrNull();
    if (row == null) return const Err(NotFoundFailure());
    if (row.status != PendingStatus.pending.name) {
      return const Err(ValidationFailure({'status': 'Este movimiento ya se revisó'}));
    }
    final draft = PendingDraftCodec.decode(row.payloadJson);
    final issues = DraftBuilder.issuesOf(
      draft,
      accounts: await _activeAccounts(),
      baseCurrency: (await _settings.get()).baseCurrency,
    );
    // The form validates whatever the user fixed; only declined and damaged
    // items can never become a movement.
    final blocking = edited == null
        ? issues.where((i) => i != PendingIssue.possibleDuplicate)
        : issues.where((i) => i == PendingIssue.declined || i == PendingIssue.damaged);
    if (draft == null || blocking.isNotEmpty) {
      return const Err(ValidationFailure({'pending': 'Revisa este movimiento antes de aprobarlo'}));
    }

    final tx = edited != null
        ? edited.copyWith(id: null, origin: TransactionOrigin.paste, externalRef: 'paste|$id')
        : DraftBuilder.toTransactionDraft(draft, pendingId: id);

    return _db.transaction<Result<String>>(() async {
      final saved = await _transactions.save(tx);
      switch (saved) {
        case Err(:final failure):
          return Err(failure);
        case Ok(:final value):
          final updated =
              await (_db.update(
                _db.pendingItems,
              )..where((p) => p.id.equals(id) & p.status.equals(PendingStatus.pending.name))).write(
                PendingItemsCompanion(
                  status: Value(PendingStatus.approved.name),
                  transactionId: Value(value.id),
                  decidedAt: Value(_clock.nowUtcMs()),
                ),
              );
          // Undo the movement if the item changed meanwhile.
          if (updated != 1) throw StateError('pending item changed while approving');
          return Ok(value.id);
      }
    });
  }

  @override
  Future<Result<BatchOutcome>> approveReady() => guardStorage('inbox.approveReady', () async {
    final ready = (await watchPending().first).where((i) => i.isReady).toList();
    var approved = 0;
    var failed = 0;
    for (final item in ready) {
      final r = await approve(item.id);
      r is Ok ? approved++ : failed++;
    }
    return Ok(BatchOutcome(approved: approved, failed: failed));
  });

  @override
  Future<Result<void>> reject(String id) => guardStorage('inbox.reject', () async {
    final n =
        await (_db.update(
          _db.pendingItems,
        )..where((p) => p.id.equals(id) & p.status.equals(PendingStatus.pending.name))).write(
          PendingItemsCompanion(
            status: Value(PendingStatus.rejected.name),
            decidedAt: Value(_clock.nowUtcMs()),
          ),
        );
    return n == 1 ? const Ok(null) : const Err(NotFoundFailure());
  });

  @override
  Future<Result<void>> undoReject(String id) => guardStorage('inbox.undoReject', () async {
    final n =
        await (_db.update(
          _db.pendingItems,
        )..where((p) => p.id.equals(id) & p.status.equals(PendingStatus.rejected.name))).write(
          PendingItemsCompanion(
            status: Value(PendingStatus.pending.name),
            decidedAt: const Value(null),
          ),
        );
    return n == 1 ? const Ok(null) : const Err(NotFoundFailure());
  });

  @override
  Future<Result<int>> purgeDecided() => guardStorage('inbox.purge', () async {
    final limit = _clock.nowUtcMs() - _retention.inMilliseconds;
    final n =
        await (_db.delete(_db.pendingItems)..where(
              (p) =>
                  p.status.isIn([PendingStatus.approved.name, PendingStatus.rejected.name]) &
                  p.decidedAt.isSmallerThanValue(limit),
            ))
            .go();
    return Ok(n);
  });
}
