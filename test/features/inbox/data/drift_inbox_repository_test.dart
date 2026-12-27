import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/accounts/data/drift_account_repository.dart';
import 'package:finan_app/features/accounts/data/drift_main_wallet_repository.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/categories/data/drift_category_repository.dart';
import 'package:finan_app/features/categories/domain/category.dart';
import 'package:finan_app/features/counterparties/data/drift_counterparty_repository.dart';
import 'package:finan_app/features/inbox/data/drift_inbox_repository.dart';
import 'package:finan_app/features/inbox/domain/captured_notification.dart';
import 'package:finan_app/features/inbox/domain/inbox_repository.dart';
import 'package:finan_app/features/inbox/domain/pending_draft.dart';
import 'package:finan_app/features/inbox/domain/pending_item.dart';
import 'package:finan_app/features/inbox/domain/read_alert.dart';
import 'package:finan_app/features/inbox/domain/readers/alert_reader.dart';
import 'package:finan_app/features/settings/data/drift_settings_repository.dart';
import 'package:finan_app/features/transactions/data/drift_transaction_repository.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:flutter_test/flutter_test.dart';

class _Clock extends Clock {
  DateTime current = DateTime(2026, 12, 20, 9);

  @override
  DateTime now() => current;

  @override
  int nowUtcMs() => current.toUtc().millisecondsSinceEpoch;
}

String _fixture(String name) => File('test/features/inbox/fixtures/$name').readAsStringSync();

void main() {
  late AppDatabase db;
  late _Clock clock;
  late DriftTransactionRepository txs;
  late DriftInboxRepository inbox;
  late String cardId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    clock = _Clock();
    final ids = IdGenerator();
    final accounts = DriftAccountRepository(db, clock, ids);
    txs = DriftTransactionRepository(db, clock, ids, DriftCounterpartyRepository(db, clock, ids));
    inbox = DriftInboxRepository(db, clock, ids, txs, accounts, DriftSettingsRepository(db, clock));
    final saved = await accounts.save(
      Account(
        id: '',
        name: 'Visa',
        type: AccountType.creditCard,
        currencyCode: 'DOP',
        openingBalanceMinor: 0,
        openingDate: DateTime(2026, 1),
        last4: '1111',
      ),
    );
    cardId = (saved as Ok<Account>).value.id;
  });
  tearDown(() => db.close());

  Future<String> paste(String text) async {
    final r = await inbox.addFromPaste(text);
    return ((r as Ok<PasteOutcome>).value as Added).id;
  }

  Future<List<TransactionRow>> txRows() => db.select(db.transactions).get();

  String purchase(int pesos, String day, {String extra = ''}) =>
      'Compra $extra RD\$$pesos.00 en TIENDA tarjeta ****1111 el $day/12/2026';

  test('paste creates a ready pending item and no transaction', () async {
    await paste(_fixture('popular_consumo_tabs.txt'));
    final items = await inbox.watchPending().first;
    expect(items, hasLength(1));
    expect(items.single.isReady, isTrue);
    expect(items.single.draft!.accountId, cardId);
    expect(items.single.source, PendingSource.paste);
    expect(await txRows(), isEmpty);
    expect(await inbox.watchPendingCount().first, 1);
  });

  test('the same text twice is already pasted', () async {
    await paste(_fixture('popular_consumo_tabs.txt'));
    final again = await inbox.addFromPaste(_fixture('popular_consumo_tabs.txt'));
    expect((again as Ok<PasteOutcome>).value, isA<AlreadyPasted>());
    expect(await inbox.watchPending().first, hasLength(1));
  });

  test('text without an amount creates nothing', () async {
    final r = await inbox.addFromPaste('hola');
    expect((r as Ok<PasteOutcome>).value, isA<NoAmount>());
    expect(await db.select(db.pendingItems).get(), isEmpty);
  });

  test('a matching live transaction marks a possible duplicate', () async {
    await txs.save(
      TransactionDraft(
        kind: TransactionKind.expense,
        accountId: cardId,
        amountMinor: 64998,
        occurredAt: DateTime(2026, 12, 19, 15),
      ),
    );
    await paste(_fixture('popular_consumo_tabs.txt'));
    final item = (await inbox.watchPending().first).single;
    expect(item.issues, [PendingIssue.possibleDuplicate]);
  });

  test('approve creates one paste transaction and closes the item', () async {
    final id = await paste(_fixture('popular_consumo_tabs.txt'));
    final r = await inbox.approve(id);
    final txId = (r as Ok<String>).value;
    final rows = await txRows();
    expect(rows, hasLength(1));
    expect(rows.single.id, txId);
    expect(rows.single.origin, 'paste');
    expect(rows.single.externalRef, 'paste|$id');
    expect(rows.single.amountMinor, 64998);
    final pending = await db.select(db.pendingItems).getSingle();
    expect(pending.status, 'approved');
    expect(pending.transactionId, txId);
    expect(await inbox.watchPending().first, isEmpty);
  });

  test('approve twice creates one transaction', () async {
    final id = await paste(_fixture('popular_consumo_tabs.txt'));
    await inbox.approve(id);
    final second = await inbox.approve(id);
    expect((second as Err<String>).failure, isA<ValidationFailure>());
    expect(await txRows(), hasLength(1));
  });

  test('approve with an edit keeps the edit but marks paste origin', () async {
    final id = await paste(_fixture('popular_consumo_tabs.txt'));
    final edited = TransactionDraft(
      kind: TransactionKind.expense,
      accountId: cardId,
      amountMinor: 70000,
      occurredAt: DateTime(2026, 12, 18, 12),
      description: 'Helados',
    );
    await inbox.approve(id, edited: edited);
    final row = (await txRows()).single;
    expect(row.amountMinor, 70000);
    expect(row.description, 'Helados');
    expect(row.origin, 'paste');
    expect(row.externalRef, 'paste|$id');
  });

  test('a failed save leaves the item pending', () async {
    final id = await paste(_fixture('popular_consumo_tabs.txt'));
    final edited = TransactionDraft(
      kind: TransactionKind.expense,
      accountId: 'ghost',
      amountMinor: 100,
      occurredAt: DateTime(2026, 12, 18, 12),
    );
    expect(await inbox.approve(id, edited: edited), isA<Err<String>>());
    expect(await txRows(), isEmpty);
    expect((await db.select(db.pendingItems).getSingle()).status, 'pending');
  });

  test('archived account makes item not ready', () async {
    final id = await paste(_fixture('popular_consumo_tabs.txt'));
    await (db.update(
      db.accounts,
    )..where((a) => a.id.equals(cardId))).write(const AccountsCompanion(isArchived: Value(true)));
    final item = (await inbox.watchPending().first).single;
    expect(item.issues, contains(PendingIssue.missingAccount));
    expect(await inbox.approve(id), isA<Err<String>>());
    final batch = await inbox.approveReady();
    expect((batch as Ok<BatchOutcome>).value.approved, 0);
    expect(await txRows(), isEmpty);
  });

  test('approve ready skips duplicates and declined', () async {
    await paste(purchase(100, '01'));
    await paste(purchase(200, '02'));
    await txs.save(
      TransactionDraft(
        kind: TransactionKind.expense,
        accountId: cardId,
        amountMinor: 30000,
        occurredAt: DateTime(2026, 12, 3, 12),
      ),
    );
    await paste(purchase(300, '03'));
    await paste(purchase(50, '04', extra: 'declinada'));

    final r = await inbox.approveReady();
    final outcome = (r as Ok<BatchOutcome>).value;
    expect(outcome.approved, 2);
    expect(outcome.failed, 0);
    expect(await inbox.watchPending().first, hasLength(2));
    expect(await txRows(), hasLength(3));
  });

  test('reject then undo brings the item back', () async {
    final id = await paste(_fixture('popular_consumo_tabs.txt'));
    await inbox.reject(id);
    expect(await inbox.watchPending().first, isEmpty);
    await inbox.undoReject(id);
    expect(await inbox.watchPending().first, hasLength(1));
  });

  test('purge removes only items decided more than 30 days ago', () async {
    final oldId = await paste(purchase(100, '01'));
    await inbox.reject(oldId);
    clock.current = DateTime(2027, 1, 25, 9);
    final recentId = await paste(purchase(200, '02'));
    await inbox.reject(recentId);
    final pendingId = await paste(purchase(300, '03'));

    final r = await inbox.purgeDecided();
    expect((r as Ok<int>).value, 1);
    final left = (await db.select(db.pendingItems).get()).map((p) => p.id).toSet();
    expect(left, {recentId, pendingId});
  });

  test('a damaged payload can only be discarded', () async {
    await db
        .into(db.pendingItems)
        .insert(
          PendingItemsCompanion.insert(
            id: 'bad',
            source: 'paste',
            payloadJson: '{"v":1,"cmd":"x"}',
            confidenceBp: 0,
            dedupeHash: 'h',
            createdAt: 1,
          ),
        );
    final item = (await inbox.watchPending().first).single;
    expect(item.draft, isNull);
    expect(item.issues, [PendingIssue.damaged]);
    expect(await inbox.approve('bad'), isA<Err<String>>());
    expect(await inbox.reject('bad'), isA<Ok<void>>());
  });

  test('an item with raw text is unreadable', () async {
    await db
        .into(db.pendingItems)
        .insert(
          PendingItemsCompanion.insert(
            id: 'raw',
            source: 'notification',
            payloadJson: '',
            confidenceBp: 0,
            dedupeHash: 'h',
            createdAt: 1,
            rawText: const Value('x'),
          ),
        );
    final item = (await inbox.watchPending().first).single;
    expect(item.source, PendingSource.notification);
    expect(item.draft, isNull);
    expect(item.rawText, 'x');
    expect(item.issues, [PendingIssue.unreadable]);
  });

  group('suggested category', () {
    const shop = 'TIENDA DEMO';
    late DriftCategoryRepository categories;
    late String food;
    late String fun;

    Future<String> category(String name, {CategoryKind kind = CategoryKind.expense}) async {
      final r = await categories.save(Category(id: '', kind: kind, name: name));
      return (r as Ok<Category>).value.id;
    }

    setUp(() async {
      categories = DriftCategoryRepository(db, clock, IdGenerator());
      food = await category('Comida demo');
      fun = await category('Ocio demo');
    });

    String alert(int pesos, {String day = '01'}) =>
        'Compra RD\$$pesos.00 en $shop, tarjeta ****1111 el $day/12/2026';

    Future<String> spend(
      String? categoryId, {
      String description = shop,
      String? counterparty,
      int day = 1,
    }) async {
      final r = await txs.save(
        TransactionDraft(
          kind: TransactionKind.expense,
          accountId: cardId,
          amountMinor: 500,
          occurredAt: DateTime(2026, 11, day, 12),
          description: description,
          counterpartyName: counterparty,
          categoryId: categoryId,
        ),
      );
      return (r as Ok<TransactionEntry>).value.id;
    }

    Future<PendingDraft> draftOf(String id) async =>
        (await inbox.watchPending().first).singleWhere((i) => i.id == id).draft!;

    Future<String?> storedCategory(String id) async {
      final row = await (db.select(db.pendingItems)..where((p) => p.id.equals(id))).getSingle();
      return PendingDraftCodec.decode(row.payloadJson)!.categoryId;
    }

    Future<String?> approvedCategory(String id) async {
      final r = await inbox.approve(id);
      final txId = (r as Ok<String>).value;
      return (await txRows()).singleWhere((t) => t.id == txId).categoryId;
    }

    test('suggests the category used before in that shop', () async {
      await spend(food);
      final id = await paste(alert(100));
      final draft = await draftOf(id);
      expect(draft.description, shop);
      expect(draft.categoryId, food);
      expect(await storedCategory(id), food);
      expect(await approvedCategory(id), food);
    });

    test('the newest expenses decide, whatever order they were saved in', () async {
      await spend(fun, day: 9);
      await spend(food, day: 2);
      await spend(fun, day: 8);
      await spend(food, day: 1);
      await spend(food, day: 3);
      expect(await storedCategory(await paste(alert(100))), fun);
    });

    test('matches the counterparty of a past expense', () async {
      await spend(food, description: 'almuerzo', counterparty: 'Tienda  Demo');
      expect(await storedCategory(await paste(alert(100))), food);
    });

    test('loan movements do not decide', () async {
      await spend(food);
      await db
          .into(db.loans)
          .insert(
            LoansCompanion.insert(
              id: 'loan',
              createdAt: 1,
              updatedAt: 1,
              name: shop,
              direction: 'payable',
              accountId: cardId,
              principalMinor: 100000,
              currencyCode: 'DOP',
              interestRateBp: 0,
              interestMethod: 'none',
              startOn: '2026-01-01',
              frequency: 'monthly',
            ),
          );
      for (final day in [5, 6]) {
        final id = await spend(fun, day: day);
        await (db.update(
          db.transactions,
        )..where((t) => t.id.equals(id))).write(const TransactionsCompanion(loanId: Value('loan')));
      }
      expect(await storedCategory(await paste(alert(100))), food);
    });

    test('learns from a correction', () async {
      final first = await paste(alert(100));
      expect(await storedCategory(first), isNull);
      await inbox.approve(
        first,
        edited: TransactionDraft(
          kind: TransactionKind.expense,
          accountId: cardId,
          amountMinor: 10000,
          occurredAt: DateTime(2026, 12, 1, 12),
          description: shop,
          categoryId: fun,
        ),
      );
      expect(await storedCategory(await paste(alert(200, day: '02'))), fun);
    });

    test('a correction after one expense is the next suggestion', () async {
      await spend(food);
      final id = await paste(alert(100));
      expect(await storedCategory(id), food);
      await inbox.approve(
        id,
        edited: TransactionDraft(
          kind: TransactionKind.expense,
          accountId: cardId,
          amountMinor: 10000,
          occurredAt: DateTime(2026, 12, 1, 12),
          description: shop,
          categoryId: fun,
        ),
      );
      expect(await storedCategory(await paste(alert(200, day: '02'))), fun);
    });

    test('an edit with no category stays without it', () async {
      await spend(food);
      final id = await paste(alert(100));
      final r = await inbox.approve(
        id,
        edited: TransactionDraft(
          kind: TransactionKind.expense,
          accountId: cardId,
          amountMinor: 10000,
          occurredAt: DateTime(2026, 12, 1, 12),
          description: shop,
        ),
      );
      final txId = (r as Ok<String>).value;
      expect((await txRows()).singleWhere((t) => t.id == txId).categoryId, isNull);
    });

    test('an edit that still carries a dropped suggestion saves no category', () async {
      await spend(food);
      final id = await paste(alert(100));
      await categories.setArchived(food, archived: true);
      final r = await inbox.approve(
        id,
        edited: TransactionDraft(
          kind: TransactionKind.expense,
          accountId: cardId,
          amountMinor: 10000,
          occurredAt: DateTime(2026, 12, 1, 12),
          description: shop,
          categoryId: food,
        ),
      );
      final txId = (r as Ok<String>).value;
      expect((await txRows()).singleWhere((t) => t.id == txId).categoryId, isNull);
    });

    test('ignores deleted expenses and archived categories', () async {
      final deleted = await spend(food);
      await txs.delete(deleted);
      await spend(fun);
      await categories.setArchived(fun, archived: true);
      expect(await storedCategory(await paste(alert(100))), isNull);
    });

    test('an archived suggestion is dropped', () async {
      await spend(food);
      final id = await paste(alert(100));
      await categories.setArchived(food, archived: true);
      expect((await draftOf(id)).categoryId, isNull);
      expect(await approvedCategory(id), isNull);
    });

    test('an unknown, deleted or income category in the payload counts as none', () async {
      final salary = await category('Sueldo demo', kind: CategoryKind.income);
      final gone = await category('Borrada demo');
      await (db.update(
        db.categories,
      )..where((c) => c.id.equals(gone))).write(const CategoriesCompanion(deletedAt: Value(1)));
      var day = 0;
      for (final bad in ['ghost', gone, salary, '']) {
        final id = await paste(alert(100 + ++day, day: '0$day'));
        final row = await (db.select(db.pendingItems)..where((p) => p.id.equals(id))).getSingle();
        final draft = PendingDraftCodec.decode(row.payloadJson)!.copyWith(categoryId: bad);
        await (db.update(db.pendingItems)..where((p) => p.id.equals(id))).write(
          PendingItemsCompanion(payloadJson: Value(PendingDraftCodec.encode(draft))),
        );
        expect((await draftOf(id)).categoryId, isNull, reason: bad);
        expect(await approvedCategory(id), isNull, reason: bad);
      }
    });

    test('income and withdrawals get no category', () async {
      await spend(food);
      for (final name in ['popular_deposito_sucursal.txt', 'popular_retiro_sucursal.txt']) {
        final text = _fixture(name);
        final channel = AlertReaders.read(text, baseCurrency: 'DOP')!.channel!;
        await spend(food, description: channel);
        final id = await paste(text);
        expect((await draftOf(id)).description, channel);
        expect(await storedCategory(id), isNull);
      }
      final income = await paste('Deposito recibido RD\$100.00 en $shop el 01/12/2026');
      expect((await draftOf(income)).kind, AlertKind.income);
      expect(await storedCategory(income), isNull);
    });

    test('an alert without a shop gets no category', () async {
      await spend(food, description: '');
      final id = await paste('Compra RD\$100.00 tarjeta ****1111 el 01/12/2026');
      expect(await storedCategory(id), isNull);
    });

    test('a notification gets the suggestion too', () async {
      await spend(food);
      final r = await inbox.addFromNotification(
        CapturedNotification(
          id: 'n1',
          packageName: 'do.popular',
          appLabel: 'Popular',
          postedAtMs: DateTime(2026, 12, 1, 10).millisecondsSinceEpoch,
          notificationKey: 'k1',
          text: alert(100),
        ),
      );
      final id = ((r as Ok<NotificationOutcome>).value as NotificationAdded).id;
      expect(await storedCategory(id), food);
    });
  });

  group('notifications', () {
    final posted = DateTime(2026, 12, 19, 10).millisecondsSinceEpoch;

    CapturedNotification notif(
      String text, {
      String id = 'n1',
      String key = 'k1',
      int? at,
      String label = 'Popular',
    }) => CapturedNotification(
      id: id,
      packageName: 'do.popular',
      appLabel: label,
      postedAtMs: at ?? posted,
      notificationKey: key,
      text: text,
    );

    Future<NotificationOutcome> add(CapturedNotification n) async =>
        (await inbox.addFromNotification(n) as Ok<NotificationOutcome>).value;

    const readable = 'Consumo RD\$649.98 terminada en 1111 el 19/12/2026 en HELADOS';

    test(
      'a readable notification becomes a draft with notification source and no transaction',
      () async {
        final out = await add(notif(readable));
        expect(out, isA<NotificationAdded>());
        final item = (await inbox.watchPending().first).single;
        expect(item.source, PendingSource.notification);
        expect(item.rawText, isNull);
        expect(item.draft, isNotNull);
        expect(await txRows(), isEmpty);
      },
    );

    test('no date in the text uses the notification date', () async {
      await add(notif('Consumo RD\$100.00 terminada en 0423'));
      final item = (await inbox.watchPending().first).single;
      expect(item.draft!.occurredOn, '2026-12-19');
    });

    test('unreadable text with a money hint is kept with its text', () async {
      const text = 'Consumo aprobado por 649.98 en HELADOS';
      final out = await add(notif(text));
      expect(out, isA<NotificationUnreadable>());
      final item = (await inbox.watchPending().first).single;
      expect(item.rawText, text);
      expect(item.sourceLabel, 'Popular');
      expect(item.issues, [PendingIssue.unreadable]);
    });

    test('text without a money hint is ignored', () async {
      final out = await add(notif('Tu app tiene una nueva version'));
      expect(out, isA<NotificationIgnored>());
      expect(await db.select(db.pendingItems).get(), isEmpty);
    });

    test('a verification code is ignored even if it reaches Dart', () async {
      final out = await add(notif('Su codigo de verificacion es 123456 para su compra'));
      expect(out, isA<NotificationIgnored>());
      expect(await db.select(db.pendingItems).get(), isEmpty);
    });

    test('the same notification twice is already seen', () async {
      await add(notif(readable));
      expect(await add(notif(readable)), isA<NotificationAlreadySeen>());
      expect(await db.select(db.pendingItems).get(), hasLength(1));
    });

    test('a repost with another post time and the same text adds nothing', () async {
      await add(notif(readable));
      final out = await add(notif(readable, at: posted + 60000));
      expect(out, isA<NotificationAlreadySeen>());
      expect(await db.select(db.pendingItems).get(), hasLength(1));
    });

    test('a repost after the item was approved or discarded adds nothing', () async {
      await add(notif(readable));
      final id = (await db.select(db.pendingItems).getSingle()).id;
      expect(await inbox.approve(id), isA<Ok<String>>());
      expect(await add(notif(readable, at: posted + 60000)), isA<NotificationAlreadySeen>());

      const other = 'Consumo aprobado por 649.98 en HELADOS';
      await add(notif(other, key: 'k2'));
      final rows = await db.select(db.pendingItems).get();
      final pendingId = rows.firstWhere((r) => r.status == 'pending').id;
      await inbox.reject(pendingId);
      expect(
        await add(notif(other, key: 'k2', at: posted + 120000)),
        isA<NotificationAlreadySeen>(),
      );
      expect(await db.select(db.pendingItems).get(), hasLength(2));
      expect((await db.select(db.pendingItems).get()).where((r) => r.status == 'pending'), isEmpty);
    });

    test('undecided unreadable text is purged after 30 days, readable pending stays', () async {
      await add(notif('Consumo aprobado por 649.98 en HELADOS', at: posted));
      await add(notif(readable, key: 'k2', at: posted));
      clock.current = DateTime.fromMillisecondsSinceEpoch(posted).add(const Duration(days: 31));
      final r = await inbox.purgeDecided();
      expect((r as Ok<int>).value, 1);
      final left = await db.select(db.pendingItems).get();
      expect(left, hasLength(1));
      expect(left.single.rawText, isNull);
    });

    test('long numbers are masked before storing', () async {
      await add(notif('Consumo aprobado por 649.98 con tarjeta 4111111111111111'));
      final row = await db.select(db.pendingItems).getSingle();
      expect(row.rawText, isNot(contains('4111111111111111')));
    });

    test('approving an unreadable item needs the form and clears its text', () async {
      await add(notif('Consumo aprobado por 649.98 en HELADOS'));
      final id = (await db.select(db.pendingItems).getSingle()).id;
      final r = await inbox.approve(id);
      expect((r as Err<String>).failure, isA<ValidationFailure>());
      final edited = TransactionDraft(
        kind: TransactionKind.expense,
        accountId: cardId,
        amountMinor: 64998,
        occurredAt: DateTime(2026, 12, 19, 12),
      );
      expect(await inbox.approve(id, edited: edited), isA<Ok<String>>());
      final row = await db.select(db.pendingItems).getSingle();
      expect(row.rawText, isNull);
      expect(row.status, 'approved');
      final tx = (await txRows()).single;
      expect(tx.externalRef, 'notification|$id');
      expect(tx.origin, 'paste');
    });

    test('approving a readable notification uses a notification external ref', () async {
      await add(notif(readable));
      final id = (await db.select(db.pendingItems).getSingle()).id;
      expect(await inbox.approve(id), isA<Ok<String>>());
      expect((await txRows()).single.externalRef, 'notification|$id');
    });

    test('rejecting an unreadable item clears its text', () async {
      await add(notif('Consumo aprobado por 649.98 en HELADOS'));
      final id = (await db.select(db.pendingItems).getSingle()).id;
      expect(await inbox.reject(id), isA<Ok<void>>());
      final row = await db.select(db.pendingItems).getSingle();
      expect(row.rawText, isNull);
      expect(row.status, 'rejected');
    });

    test('undoing the discard of an unreadable item is refused', () async {
      await add(notif('Consumo aprobado por 649.98 en HELADOS'));
      final id = (await db.select(db.pendingItems).getSingle()).id;
      await inbox.reject(id);
      expect(await inbox.undoReject(id), isA<Err<void>>());
      expect((await db.select(db.pendingItems).getSingle()).status, 'rejected');
    });

    test('fromMap needs every field with its type', () {
      final ok = {
        'id': 'a',
        'packageName': 'p',
        'appLabel': 'l',
        'postedAtMs': 5,
        'notificationKey': 'k',
        'text': 't',
      };
      expect(CapturedNotification.fromMap(ok)?.postedAtMs, 5);
      expect(CapturedNotification.fromMap({...ok, 'postedAtMs': '5'}), isNull);
      expect(CapturedNotification.fromMap({...ok, 'extra': 1}), isNull);
      expect(CapturedNotification.fromMap({...ok}..remove('text')), isNull);
    });
  });

  group('withdrawals and the wallet', () {
    late DriftAccountRepository accounts;
    late DriftMainWalletRepository wallets;
    late String bankId;

    Future<String> account(String name, AccountType type, {String? last4}) async {
      final r = await accounts.save(
        Account(
          id: '',
          name: name,
          type: type,
          currencyCode: 'DOP',
          openingBalanceMinor: 0,
          openingDate: DateTime(2026, 1),
          last4: last4,
        ),
      );
      return (r as Ok<Account>).value.id;
    }

    setUp(() async {
      accounts = DriftAccountRepository(db, clock, IdGenerator());
      wallets = DriftMainWalletRepository(db);
      bankId = await account('Banco Demo', AccountType.checking, last4: '2222');
    });

    const text = r'Retiro de RD$3,000.00 de su cuenta ****2222 el 19/12/2026';

    test('a wallet created later completes the waiting withdrawal', () async {
      final id = await paste(text);
      expect((await inbox.watchPending().first).single.issues, [PendingIssue.missingDestination]);
      expect(await inbox.approve(id), isA<Err<String>>());

      final wallet = await account('Cartera/monedero', AccountType.cash);
      final item = (await inbox.watchPending().first).single;
      expect(item.isReady, isTrue);
      expect(item.draft!.toAccountId, wallet);
      expect(await inbox.approve(id), isA<Ok<String>>());
      final tx = (await txRows()).single;
      expect((tx.kind, tx.accountId, tx.toAccountId), ('transfer', bankId, wallet));
    });

    test('with several it goes to the main one, chosen before or after', () async {
      await account('Caja', AccountType.cash);
      final wallet = await account('Cartera', AccountType.cash);
      final id = await paste(text);
      expect((await inbox.watchPending().first).single.isReady, isFalse);

      expect(await wallets.set('DOP', wallet), isA<Ok<void>>());
      expect((await inbox.watchPending().first).single.draft!.toAccountId, wallet);
      expect(await inbox.approve(id), isA<Ok<String>>());
      expect((await txRows()).single.toAccountId, wallet);
    });

    test('choosing the main wallet refreshes the open inbox', () async {
      await account('Caja', AccountType.cash);
      final wallet = await account('Cartera', AccountType.cash);
      await paste(text);
      final ready = inbox.watchPending().firstWhere((l) => l.single.isReady);
      await wallets.set('DOP', wallet);
      expect((await ready).single.draft!.toAccountId, wallet);
    });

    test('only a live cash account of that currency can be the main one', () async {
      final cash = await account('Cartera', AccountType.cash);
      expect(await wallets.set('DOP', bankId), isA<Err<void>>());
      expect(await wallets.set('USD', cash), isA<Err<void>>());
      expect(await wallets.set('DOP', 'nope'), isA<Err<void>>());
      expect(await wallets.watch().first, isEmpty);
      await wallets.set('DOP', cash);
      expect(await wallets.watch().first, {'DOP': cash});
      await wallets.clear('DOP');
      expect(await wallets.watch().first, isEmpty);
    });
  });
}
