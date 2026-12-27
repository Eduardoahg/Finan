import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/repository_guard.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/id_generator.dart';
import '../../accounts/data/drift_main_wallet_repository.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/domain/account_repository.dart';
import '../../settings/domain/app_settings.dart';
import '../../transactions/domain/transaction_entry.dart';
import '../../transactions/domain/transaction_repository.dart';
import '../domain/captured_notification.dart';
import '../domain/category_suggester.dart';
import '../domain/draft_builder.dart';
import '../domain/inbox_repository.dart';
import '../domain/notification_text_filter.dart';
import '../domain/pending_draft.dart';
import '../domain/pending_item.dart';
import '../domain/read_alert.dart';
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
  late final _wallets = DriftMainWalletRepository(_db);

  static const _retention = Duration(days: 30);
  static final _sha256 = Sha256();

  // ---------------------------------------------------------------- reads

  @override
  Stream<List<PendingItem>> watchPending() => _db
      .customSelect(
        "SELECT * FROM pending_items WHERE status = 'pending' ORDER BY created_at DESC, id",
        readsFrom: {_db.pendingItems, _db.accounts, _db.userSettings, _db.categories, _db.appMeta},
      )
      .watch()
      .asyncMap((rows) async {
        final accounts = await _activeAccounts();
        final base = (await _settings.get()).baseCurrency;
        final categories = await _liveExpenseCategoryIds();
        final wallets = await _wallets.get();
        return [
          for (final row in rows)
            _toItem(_db.pendingItems.map(row.data), accounts, base, categories, wallets),
        ];
      });

  @override
  Stream<int> watchPendingCount() => _db
      .customSelect(
        "SELECT COUNT(*) AS n FROM pending_items WHERE status = 'pending'",
        readsFrom: {_db.pendingItems},
      )
      .watchSingle()
      .map((row) => row.read<int>('n'));

  PendingItem _toItem(
    PendingItemRow row,
    List<Account> accounts,
    String base,
    Set<String> categories,
    Map<String, String> wallets,
  ) {
    final raw = row.rawText;
    var draft = raw != null
        ? null
        : _withLiveCategory(PendingDraftCodec.decode(row.payloadJson), categories);
    if (draft != null) draft = DraftBuilder.withWallet(draft, accounts, mainWallets: wallets);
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

  // ----------------------------------------------------------- categories

  Future<Set<String>> _liveExpenseCategoryIds() async {
    final c = _db.categories;
    final query = _db.selectOnly(c)
      ..addColumns([c.id])
      ..where(c.kind.equals('expense') & c.isArchived.equals(false) & c.deletedAt.isNull());
    return {for (final row in await query.get()) row.read(c.id)!};
  }

  /// The payload is untrusted and categories change: a category that is not
  /// a live expense one counts as none.
  static PendingDraft? _withLiveCategory(PendingDraft? draft, Set<String> live) {
    if (draft == null || draft.categoryId == null) return draft;
    if (draft.kind == AlertKind.expense && live.contains(draft.categoryId)) return draft;
    return draft.copyWith(categoryId: null);
  }

  /// The category the expenses of [merchant] usually have. Loan movements
  /// are left out: they carry the loan's name and an automatic category.
  Future<String?> _suggestCategory(String merchant) async {
    final t = _db.transactions;
    final c = _db.categories;
    final p = _db.counterparties;
    final query =
        _db.selectOnly(t).join([
            innerJoin(c, c.id.equalsExp(t.categoryId), useColumns: false),
            leftOuterJoin(p, p.id.equalsExp(t.counterpartyId), useColumns: false),
          ])
          ..addColumns([t.description, p.name, t.categoryId])
          ..where(
            t.kind.equals(TransactionKind.expense.name) &
                t.deletedAt.isNull() &
                t.loanId.isNull() &
                c.kind.equals('expense') &
                c.isArchived.equals(false) &
                c.deletedAt.isNull(),
          )
          ..orderBy([OrderingTerm.desc(t.occurredAt), OrderingTerm.desc(t.createdAt)]);
    final rows = await query.get();
    return CategorySuggester.pick(
      merchant,
      rows.map(
        (row) => (
          description: row.read(t.description)!,
          counterparty: row.read(p.name),
          categoryId: row.read(t.categoryId)!,
        ),
      ),
    );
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

    final id = await _insertDraft(
      alert,
      refHash: refHash,
      source: PendingSource.paste,
      todayIso: LocalDates.format(_clock.now()),
      createdAtMs: _clock.nowUtcMs(),
    );
    return id == null ? const Ok(AlreadyPasted()) : Ok(Added(id));
  });

  /// Builds the draft for [alert] and stores it. Null when the same text
  /// is already pending (the partial unique index caught a race).
  Future<String?> _insertDraft(
    ReadAlert alert, {
    required String refHash,
    required PendingSource source,
    required String todayIso,
    required int createdAtMs,
    String? sourceLabel,
  }) async {
    final accounts = await _activeAccounts();
    var draft = DraftBuilder.build(alert, accounts: accounts, todayIso: todayIso);
    final merchant = DraftBuilder.merchantToSuggest(alert);
    if (merchant != null) {
      draft = draft.copyWith(categoryId: await _suggestCategory(merchant));
    }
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
              source: source.name,
              payloadJson: PendingDraftCodec.encode(draft),
              confidenceBp: draft.confidenceBp,
              dedupeHash: dedupe,
              sourceRefHash: Value(refHash),
              createdAt: createdAtMs,
              sourceLabel: Value(sourceLabel),
            ),
          );
    } on Object catch (e) {
      // Same text pasted concurrently: the partial unique index caught it.
      // Matched on the message so it also works on Web (no dart:ffi there).
      if (e.toString().contains('UNIQUE constraint failed')) return null;
      rethrow;
    }
    return id;
  }

  // --------------------------------------------------------- notifications

  static const _labelMax = 60;

  @override
  Future<Result<NotificationOutcome>> addFromNotification(CapturedNotification n) =>
      guardStorage('inbox.notification', () async {
        final messageHash = await _hash('${n.packageName}|${n.notificationKey}|${n.postedAtMs}');
        if (await _messageSeen(messageHash)) return const Ok(NotificationAlreadySeen());

        final text = NotificationTextFilter.prepare(n.text);
        if (NotificationTextFilter.looksLikeVerificationCode(text)) {
          await _markSeen(messageHash);
          return const Ok(NotificationIgnored());
        }

        final base = (await _settings.get()).baseCurrency;
        final alert = AlertReaders.read(text, baseCurrency: base);
        if (alert == null && !NotificationTextFilter.hasMoneyHint(text)) {
          return const Ok(NotificationIgnored());
        }

        final refHash = await _hash(
          AlertReaders.normalize(text).replaceAll(RegExp(r'\s+'), ' ').trim().toLowerCase(),
        );
        final postedAt = DateTime.fromMillisecondsSinceEpoch(n.postedAtMs);
        final label = String.fromCharCodes(n.appLabel.runes.take(_labelMax));

        // Identity without postTime: Android re-posts an updated notification
        // with the same key and text but a new time. Survives approve/discard.
        final contentHash = await _hash('content|${n.packageName}|${n.notificationKey}|$refHash');

        return _db.transaction<Result<NotificationOutcome>>(() async {
          if (await _messageSeen(contentHash)) {
            await _markSeen(messageHash);
            return const Ok(NotificationAlreadySeen());
          }
          if (await _pendingWithRef(refHash)) {
            await _markSeen(messageHash);
            return const Ok(NotificationAlreadySeen());
          }
          final String? id;
          if (alert != null) {
            id = await _insertDraft(
              alert,
              refHash: refHash,
              source: PendingSource.notification,
              todayIso: LocalDates.format(postedAt),
              createdAtMs: n.postedAtMs,
              sourceLabel: label,
            );
          } else {
            id = await _insertUnreadable(text, refHash, label, n.postedAtMs);
          }
          await _markSeen(messageHash);
          if (id != null) await _markSeen(contentHash);
          if (id == null) return const Ok(NotificationAlreadySeen());
          return Ok(alert != null ? NotificationAdded(id) : NotificationUnreadable(id));
        });
      });

  Future<String?> _insertUnreadable(String text, String refHash, String label, int at) async {
    final id = _ids.next();
    try {
      await _db
          .into(_db.pendingItems)
          .insert(
            PendingItemsCompanion.insert(
              id: id,
              source: PendingSource.notification.name,
              payloadJson: '',
              confidenceBp: 0,
              dedupeHash: refHash,
              sourceRefHash: Value(refHash),
              createdAt: at,
              rawText: Value(text),
              sourceLabel: Value(label),
            ),
          );
    } on Object catch (e) {
      if (e.toString().contains('UNIQUE constraint failed')) return null;
      rethrow;
    }
    return id;
  }

  Future<bool> _messageSeen(String hash) async =>
      await (_db.select(_db.processedMessages)
            ..where((m) => m.messageIdHash.equals(hash))
            ..limit(1))
          .getSingleOrNull() !=
      null;

  Future<void> _markSeen(String hash) => _db
      .into(_db.processedMessages)
      .insert(
        ProcessedMessagesCompanion.insert(messageIdHash: hash, processedAt: _clock.nowUtcMs()),
        mode: InsertMode.insertOrIgnore,
      );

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
    final unreadable = row.rawText != null;
    if (unreadable && edited == null) {
      return const Err(ValidationFailure({'pending': 'Llena este movimiento antes de aprobarlo'}));
    }
    final source = PendingSource.values.byName(row.source);
    final TransactionDraft tx;
    if (unreadable) {
      tx = edited!.copyWith(
        id: null,
        origin: TransactionOrigin.paste,
        externalRef: '${source.name}|$id',
      );
    } else {
      final stored = PendingDraftCodec.decode(row.payloadJson);
      final accounts = await _activeAccounts();
      var draft = _withLiveCategory(stored, await _liveExpenseCategoryIds());
      if (draft != null) {
        final wallets = await _wallets.get();
        draft = DraftBuilder.withWallet(draft, accounts, mainWallets: wallets);
      }
      final issues = DraftBuilder.issuesOf(
        draft,
        accounts: accounts,
        baseCurrency: (await _settings.get()).baseCurrency,
      );
      // The form validates whatever the user fixed; only declined and damaged
      // items can never become a movement.
      final blocking = edited == null
          ? issues.where((i) => i != PendingIssue.possibleDuplicate)
          : issues.where((i) => i == PendingIssue.declined || i == PendingIssue.damaged);
      if (draft == null || blocking.isNotEmpty) {
        return const Err(
          ValidationFailure({'pending': 'Revisa este movimiento antes de aprobarlo'}),
        );
      }
      // The form shows a suggestion that is gone as "no category" but still
      // carries its id: that is not something the person chose.
      final dropped = draft.categoryId == null ? stored?.categoryId : null;
      tx = edited != null
          ? edited.copyWith(
              id: null,
              origin: TransactionOrigin.paste,
              externalRef: '${source.name}|$id',
              categoryId: edited.categoryId == dropped ? null : edited.categoryId,
            )
          : DraftBuilder.toTransactionDraft(draft, pendingId: id, source: source);
    }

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
                  rawText: const Value(null),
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
            rawText: const Value(null),
          ),
        );
    return n == 1 ? const Ok(null) : const Err(NotFoundFailure());
  });

  @override
  Future<Result<void>> undoReject(String id) => guardStorage('inbox.undoReject', () async {
    final n =
        // An unreadable item (empty payload) lost its text on reject, so there
        // is nothing to bring back.
        await (_db.update(_db.pendingItems)..where(
              (p) =>
                  p.id.equals(id) &
                  p.status.equals(PendingStatus.rejected.name) &
                  p.payloadJson.equals('').not(),
            ))
            .write(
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
    // Unreadable notifications nobody decided: their text goes too (spec).
    final stale =
        await (_db.delete(_db.pendingItems)..where(
              (p) =>
                  p.status.equals(PendingStatus.pending.name) &
                  p.rawText.isNotNull() &
                  p.createdAt.isSmallerThanValue(limit),
            ))
            .go();
    return Ok(n + stale);
  });
}
