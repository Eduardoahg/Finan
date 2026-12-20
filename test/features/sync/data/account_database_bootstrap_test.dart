import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' hide DatabaseOpener, isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/db/local_database_store.dart';
import 'package:finan_app/core/db/open_databases.dart';
import 'package:finan_app/core/db/seed.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/sync/device_registry.dart';
import 'package:finan_app/core/sync/sync_engine.dart';
import 'package:finan_app/core/sync/sync_meta_keys.dart';
import 'package:finan_app/core/sync/sync_remote.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/core/utils/deterministic_ids.dart';
import 'package:finan_app/features/sync/data/account_data_eraser.dart';
import 'package:finan_app/features/sync/data/account_database_bootstrap.dart';
import 'package:finan_app/features/sync/domain/setup_outcome.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../core/sync/fake_sync_remote.dart';

const _user = 'user-1';

/// [LocalDatabaseStore] over a temporary directory, opening through the same
/// opener as the bootstrap.
class DirStore implements LocalDatabaseStore {
  DirStore(this.dir, this.open);

  final Directory dir;
  final DatabaseOpener open;

  File file(String name) => File('${dir.path}/$name.sqlite');

  @override
  Future<bool> hasData(String name) async {
    if (!file(name).existsSync()) return false;
    final db = open(name, const Seeder.none());
    try {
      return (await db.select(db.userSettings).get()).isNotEmpty;
    } finally {
      await db.close();
    }
  }

  @override
  Future<void> delete(String name) async {
    for (final suffix in const ['', '-wal', '-shm', '-journal']) {
      final f = File('${file(name).path}$suffix');
      if (f.existsSync()) f.deleteSync();
    }
  }
}

/// Stops the first download at its first request, with the database open.
class _GatedDownload extends FakeSyncRemote {
  _GatedDownload(FakeSyncServer server) : super(server: server, userId: _user);

  final reached = Completer<void>();
  final release = Completer<void>();

  @override
  Future<int> serverNowMs() async {
    reached.complete();
    await release.future;
    return super.serverNowMs();
  }
}

class MemRegistry implements DeviceRegistry {
  String? adopted;

  /// Writes that fail before one succeeds (secure storage refusing).
  int failWrites = 0;

  /// Fails reading who adopted the legacy database while set.
  bool failAdoptedRead = false;

  @override
  Future<String?> legacyAdoptedBy() async {
    if (failAdoptedRead) throw StateError('secure storage unavailable');
    return adopted;
  }

  final pending = <String>{};
  final pendingLegacy = <String>{};

  /// Fails every call about the remembered deletions while set.
  bool failPending = false;

  /// Fails only the changes to them while set.
  bool failPendingWrites = false;

  @override
  Future<Set<String>> pendingDeletions() async {
    if (failPending) throw StateError('secure storage unavailable');
    return {...pending};
  }

  @override
  Future<bool> pendingDeletionIncludesLegacy(String userId) async {
    if (failPending) throw StateError('secure storage unavailable');
    return pending.contains(userId) && pendingLegacy.contains(userId);
  }

  @override
  Future<void> addPendingDeletion(String userId, {bool includeLegacy = false}) async {
    if (failPending || failPendingWrites) throw StateError('secure storage unavailable');
    pending.add(userId);
    if (includeLegacy) pendingLegacy.add(userId);
  }

  @override
  Future<void> removePendingDeletion(String userId) async {
    if (failPending || failPendingWrites) throw StateError('secure storage unavailable');
    pending.remove(userId);
    pendingLegacy.remove(userId);
  }

  @override
  Future<void> markLegacyAdopted(String userId) async {
    if (failWrites > 0) {
      failWrites--;
      throw StateError('secure storage unavailable');
    }
    adopted = userId;
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory dir;
  late DatabaseOpener open;
  late DirStore store;
  late MemRegistry registry;
  late FakeSyncServer server;
  late FakeSyncRemote remote;
  late List<String> opened;
  late ClockSkew skew;
  late OpenDatabases openDatabases;
  late AccountDataEraser eraser;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('finan_bootstrap_test');
    opened = [];
    skew = ClockSkew();
    open = (name, seeder) {
      opened.add(name);
      return AppDatabase(NativeDatabase(File('${dir.path}/$name.sqlite')), seeder: seeder);
    };
    store = DirStore(dir, open);
    registry = MemRegistry();
    openDatabases = OpenDatabases();
    eraser = AccountDataEraser(
      store: store,
      open: openDatabases,
      registry: registry,
      isSignedIn: (_) => false,
    );
    server = FakeSyncServer();
    remote = FakeSyncRemote(server: server, userId: _user);
  });

  tearDown(() {
    try {
      dir.deleteSync(recursive: true);
    } on FileSystemException {
      // Windows may hold a file a moment longer; the OS cleans its temp dir.
    }
  });

  AccountDatabaseBootstrap bootstrap({SyncRemote? withRemote}) => AccountDatabaseBootstrap(
    store: store,
    registry: registry,
    remote: withRemote ?? remote,
    open: open,
    openDatabases: openDatabases,
    eraser: eraser,
    nowMs: () => 1000000000000,
    skew: skew,
  );

  final accountDb = accountDatabaseName(_user);

  test('signing in again cancels a remembered deletion before opening the database', () async {
    await bootstrap().prepare(_user);
    registry.pending.add(_user);
    expect(await bootstrap().prepare(_user), isA<SetupReady>());
    expect(registry.pending, isEmpty);
    await eraser.retryPending();
    expect(await store.hasData(accountDb), isTrue);

    // It cannot be cancelled: the database is not handed out.
    registry
      ..pending.add(_user)
      ..failPendingWrites = true;
    expect(await bootstrap().prepare(_user), isA<SetupFailed>());
  });

  test('an unreadable list of remembered deletions fails the setup, and a retry cancels', () async {
    await bootstrap().prepare(_user);
    registry
      ..pending.add(_user)
      ..failPending = true;
    expect(await bootstrap().prepare(_user), isA<SetupFailed>());

    registry.failPending = false;
    expect(await bootstrap().prepare(_user), isA<SetupReady>());
    // The user works, signs out keeping the data, and the app starts again.
    await eraser.retryPending();
    expect(await store.hasData(accountDb), isTrue);
  });

  test('erasing what the account adopted leaves nothing to adopt again', () async {
    final legacy = open(legacyDatabaseName, const Seeder());
    await legacy.select(legacy.userSettings).get();
    await legacy.close();
    expect(await bootstrap().prepare(_user), isA<SetupReady>());
    expect(registry.adopted, _user);

    expect(await eraser.erase(_user, includeLegacy: true), isA<Ok<void>>());
    expect(store.file(accountDb).existsSync(), isFalse);
    expect(store.file(legacyDatabaseName).existsSync(), isFalse);

    expect(registry.adopted, _user);
    expect(await bootstrap().prepare(_user), isA<SetupReady>());
    expect(store.file(legacyDatabaseName).existsSync(), isFalse);
  });

  test('an erase during the first download closes its database first', () async {
    server.table(_user, 'user_settings')['s'] = {'id': 's'};
    final gated = _GatedDownload(server);
    final setup = bootstrap(withRemote: gated).prepare(_user);
    addTearDown(() async {
      if (!gated.release.isCompleted) gated.release.complete();
      await setup;
    });
    await gated.reached.future;
    expect(store.file(accountDb).existsSync(), isTrue);

    // Deleting an open file fails on Windows.
    expect(await eraser.erase(_user), isA<Ok<void>>());
    expect(store.file(accountDb).existsSync(), isFalse);
    gated.release.complete();
    expect(await setup, isNot(isA<SetupReady>()));
    expect(store.file(accountDb).existsSync(), isFalse);
  });

  Future<T> withDb<T>(String name, Future<T> Function(AppDatabase db) body) async {
    final db = open(name, const Seeder.none());
    try {
      return await body(db);
    } finally {
      await db.close();
    }
  }

  Future<void> addAccount(AppDatabase db, String id) => db
      .into(db.accounts)
      .insert(
        AccountsCompanion.insert(
          id: id,
          createdAt: 1,
          updatedAt: 10,
          name: 'Efectivo',
          type: 'cash',
          currencyCode: 'DOP',
          openingDate: '2026-01-01',
          syncState: const Value(0),
        ),
      );

  Future<void> addTx(AppDatabase db, String id, String accountId) => db
      .into(db.transactions)
      .insert(
        TransactionsCompanion.insert(
          id: id,
          createdAt: 1,
          updatedAt: 10,
          kind: 'expense',
          occurredAt: 1,
          occurredOn: '2026-01-01',
          accountId: accountId,
          amountMinor: 1500,
          currencyCode: 'DOP',
          fxRateE8: 100000000,
          baseAmountMinor: 1500,
          syncState: const Value(0),
        ),
      );

  /// The pre-account database `finan`: seeded without a user, plus an
  /// account, a transaction and two meta keys.
  Future<void> createLegacy() async {
    final db = open(legacyDatabaseName, const Seeder());
    try {
      await addAccount(db, 'acc-legacy');
      await addTx(db, 'tx-legacy', 'acc-legacy');
      await db.into(db.appMeta).insert(AppMetaCompanion.insert(key: 'theme', value: 'dark'));
      await db
          .into(db.appMeta)
          .insert(AppMetaCompanion.insert(key: SyncMetaKeys.clockSkewMs, value: '42'));
    } finally {
      await db.close();
    }
  }

  /// Another device of the account uploads its seeded data, so the server
  /// holds the account's settings and categories.
  Future<Set<String>> serverWithData() async {
    final other = AppDatabase(NativeDatabase.memory(), seeder: const Seeder(userId: _user));
    final report = await SyncEngine(
      db: other,
      remote: FakeSyncRemote(server: server, userId: _user),
      userId: _user,
      nowMs: () => 1000000000000,
    ).syncOnce();
    expect(report.completed, isTrue);
    await other.close();
    return remote.rows('categories').keys.toSet();
  }

  test('a download says when unadopted local data stays aside', () async {
    await serverWithData();
    await createLegacy();
    Matcher ready({required bool hidden}) =>
        isA<SetupReady>().having((s) => s.hiddenLocalData, 'hiddenLocalData', hidden);
    expect(await bootstrap().prepare(_user), ready(hidden: true));
    expect(registry.adopted, isNull);
    // Only at that moment.
    expect(await bootstrap().prepare(_user), ready(hidden: false));

    // Adopted by someone: nothing to say.
    await store.delete(accountDb);
    registry.adopted = 'user-2';
    expect(await bootstrap().prepare(_user), ready(hidden: false));
  });

  test('an account database that already has data is ready without the network', () async {
    final db = open(accountDb, const Seeder(userId: _user));
    await db.select(db.userSettings).get();
    await db.close();

    expect(await bootstrap().prepare(_user), isA<SetupReady>());
    expect(remote.calls, 0);
  });

  test('no connection to decide needs a connection and creates nothing', () async {
    await createLegacy();
    remote.failOnCall(1);

    expect(await bootstrap().prepare(_user), isA<SetupNeedsConnection>());
    expect(await store.hasData(accountDb), isFalse);
    expect(registry.adopted, isNull);
  });

  test('an expired session also needs a connection', () async {
    remote.failOnCall(1, error: const SyncAuthException());
    expect(await bootstrap().prepare(_user), isA<SetupNeedsConnection>());
  });

  test('an empty account adopts the legacy database', () async {
    await createLegacy();
    final legacyCategories = await withDb(
      legacyDatabaseName,
      (db) async => (await db.select(db.categories).get()).length,
    );

    expect(await bootstrap().prepare(_user), isA<SetupReady>());

    await withDb(accountDb, (db) async {
      final settings = await db.select(db.userSettings).getSingle();
      expect(settings.id, DeterministicIds.userSettings(_user));
      expect(settings.userId, _user);
      expect(settings.syncState, 1);

      final account = await db.select(db.accounts).getSingle();
      expect(account.id, 'acc-legacy');
      expect(account.userId, _user);
      expect(account.syncState, 1);

      final tx = await db.select(db.transactions).getSingle();
      expect((tx.id, tx.accountId, tx.amountMinor), ('tx-legacy', 'acc-legacy', 1500));
      expect((tx.userId, tx.syncState), (_user, 1));

      final categories = await db.select(db.categories).get();
      expect(categories.length, legacyCategories);
      expect(categories.every((c) => c.userId == _user && c.syncState == 1), isTrue);

      final meta = {for (final m in await db.select(db.appMeta).get()) m.key: m.value};
      expect(meta['theme'], 'dark');
      expect(meta.containsKey(SyncMetaKeys.clockSkewMs), isFalse);
      // Only the new high-water mark; nothing of the legacy sync state.
      expect(meta.keys.where((k) => k.startsWith('sync.')), [SyncMetaKeys.stampHighWaterMs]);
    });

    expect(registry.adopted, _user);
    // The legacy database itself is left as it was.
    await withDb(legacyDatabaseName, (db) async {
      final account = await db.select(db.accounts).getSingle();
      expect((account.userId, account.syncState), (null, 0));
      final settings = await db.select(db.userSettings).getSingle();
      expect(settings.id, isNot(DeterministicIds.userSettings(_user)));
      expect(settings.userId, isNull);
    });
    expect(remote.rows('accounts'), isEmpty, reason: 'adoption itself uploads nothing');
  });

  test('an empty account without a legacy database gets a fresh seeded database', () async {
    expect(await bootstrap().prepare(_user), isA<SetupReady>());
    await withDb(accountDb, (db) async {
      final settings = await db.select(db.userSettings).getSingle();
      expect(settings.id, DeterministicIds.userSettings(_user));
      expect(settings.userId, _user);
      expect(await db.select(db.categories).get(), isNotEmpty);
      expect(await db.select(db.accounts).get(), isEmpty);
    });
    expect(registry.adopted, isNull);
  });

  test('legacy database already adopted by another account is not adopted again', () async {
    await createLegacy();
    registry.adopted = 'someone-else';

    expect(await bootstrap().prepare(_user), isA<SetupReady>());
    await withDb(accountDb, (db) async {
      expect(await db.select(db.accounts).get(), isEmpty);
      expect(await db.select(db.transactions).get(), isEmpty);
      expect((await db.select(db.userSettings).getSingle()).userId, _user);
      expect(await db.select(db.categories).get(), isNotEmpty);
    });
    expect(registry.adopted, 'someone-else');
  });

  test('an account with data is downloaded, not seeded', () async {
    final serverCategories = await serverWithData();
    await createLegacy();

    expect(await bootstrap().prepare(_user), isA<SetupReady>());
    await withDb(accountDb, (db) async {
      final local = {for (final c in await db.select(db.categories).get()) c.id};
      expect(local, serverCategories);
      expect(await db.select(db.accounts).get(), isEmpty, reason: 'legacy data is not adopted');
      final settings = await db.select(db.userSettings).getSingle();
      expect(settings.id, DeterministicIds.userSettings(_user));
      final pending = await (db.select(
        db.appMeta,
      )..where((m) => m.key.equals(SyncMetaKeys.firstPullPending))).get();
      expect(pending, isEmpty);
    });
    expect(registry.adopted, isNull);
  });

  test('an account with data never gets seeded categories', () async {
    final serverCategories = await serverWithData();
    // Calls: accountHasData, serverNowMs, pull user_settings, pull accounts;
    // the connection drops when the categories are pulled.
    remote.failOnCall(5);

    expect(await bootstrap().prepare(_user), isA<SetupNeedsConnection>());
    await withDb(accountDb, (db) async {
      expect(await db.select(db.userSettings).get(), hasLength(1));
      expect(await db.select(db.categories).get(), isEmpty, reason: 'nothing seeded locally');
    });

    // The partly downloaded database is not taken as complete: the next
    // try resumes the pull.
    expect(await bootstrap().prepare(_user), isA<SetupReady>());
    await withDb(accountDb, (db) async {
      final local = {for (final c in await db.select(db.categories).get()) c.id};
      expect(local, serverCategories);
    });

    // Complete now: ready again with no network at all.
    final callsBefore = remote.calls;
    expect(await bootstrap().prepare(_user), isA<SetupReady>());
    expect(remote.calls, callsBefore);
  });

  test('a copy that fails midway leaves no half-filled account database', () async {
    await createLegacy();
    // A row whose parent is missing: the deferred foreign key check fails
    // when the copy commits, after every other row was written.
    final legacy = AppDatabase(
      NativeDatabase(File('${dir.path}/$legacyDatabaseName.sqlite')),
      seeder: const Seeder.none(),
    );
    await legacy.customStatement('PRAGMA foreign_keys = OFF');
    await addTx(legacy, 'tx-orphan', 'acc-missing');
    await legacy.close();

    expect(await bootstrap().prepare(_user), isA<SetupFailed>());
    expect(await store.hasData(accountDb), isFalse);
    expect(registry.adopted, isNull);
    await withDb(legacyDatabaseName, (db) async {
      expect((await db.select(db.transactions).get()).length, 2, reason: 'legacy untouched');
    });
  });
  test('an adoption whose record failed is recorded on the next start', () async {
    await createLegacy();
    registry.failWrites = 1;

    expect(await bootstrap().prepare(_user), isA<SetupReady>());
    expect(registry.adopted, isNull, reason: 'the registry write failed');
    await withDb(accountDb, (db) async {
      final meta = {for (final m in await db.select(db.appMeta).get()) m.key: m.value};
      expect(meta[AccountDatabaseBootstrap.adoptedLegacyKey], '1');
    });

    expect(await bootstrap().prepare(_user), isA<SetupReady>());
    expect(registry.adopted, _user);

    // A second account with an empty cloud does not get the legacy rows.
    const other = 'user-2';
    final otherRemote = FakeSyncRemote(server: server, userId: other);
    expect(await bootstrap(withRemote: otherRemote).prepare(other), isA<SetupReady>());
    await withDb(accountDatabaseName(other), (db) async {
      expect(await db.select(db.accounts).get(), isEmpty);
      expect(await db.select(db.transactions).get(), isEmpty);
    });
  });

  test('a legacy database adopted by another account is not even opened', () async {
    await createLegacy();
    registry.adopted = 'someone-else';
    opened.clear();
    expect(await bootstrap().prepare(_user), isA<SetupReady>());
    expect(opened, isNot(contains(legacyDatabaseName)));
  });

  test('adoption raises the stamp high-water mark to the newest copied stamp', () async {
    await createLegacy();
    expect(await bootstrap().prepare(_user), isA<SetupReady>());
    await withDb(accountDb, (db) async {
      final stamps = [
        for (final c in await db.select(db.categories).get()) c.updatedAt,
        for (final a in await db.select(db.accounts).get()) a.updatedAt,
        for (final s in await db.select(db.userSettings).get()) s.updatedAt,
      ];
      final newest = stamps.reduce((a, b) => a > b ? a : b);
      final meta = await (db.select(
        db.appMeta,
      )..where((m) => m.key.equals(SyncMetaKeys.stampHighWaterMs))).getSingle();
      expect(int.parse(meta.value), greaterThanOrEqualTo(newest));
      expect(skew.highWaterMs, int.parse(meta.value));
      // A stamp issued now cannot fall behind a copied row.
      expect(skew.stamp(1), greaterThan(newest));
    });
  });

  test('two setups of the same account never run at once', () async {
    final b = bootstrap();
    final first = b.prepare(_user);
    final second = bootstrap().prepare(_user);
    expect(identical(first, second), isTrue);
    expect(await first, isA<SetupReady>());
    expect(remote.calls, 1, reason: 'one accountHasData for both');
  });

  test('a session that changes during the download leaves it unfinished', () async {
    final serverCategories = await serverWithData();
    // Another account's data on the same server.
    final b = AppDatabase(NativeDatabase.memory(), seeder: const Seeder(userId: 'user-2'));
    await SyncEngine(
      db: b,
      remote: FakeSyncRemote(server: server, userId: 'user-2'),
      userId: 'user-2',
      nowMs: () => 1000000000000,
    ).syncOnce();
    await b.close();
    // accountHasData, serverNowMs, user_settings; then user B signs in.
    remote.switchSessionOnCall(4, 'user-2');

    expect(await bootstrap().prepare(_user), isNot(isA<SetupReady>()));
    await withDb(accountDb, (db) async {
      expect(await db.select(db.categories).get(), isEmpty);
      final owners = {for (final s in await db.select(db.userSettings).get()) s.userId};
      expect(owners, {_user});
      final pending = await (db.select(
        db.appMeta,
      )..where((m) => m.key.equals(SyncMetaKeys.firstPullPending))).get();
      expect(pending, hasLength(1), reason: 'the download stays unfinished');
    });

    // Back to the right session: the download resumes and completes.
    remote.session = _user;
    expect(await bootstrap().prepare(_user), isA<SetupReady>());
    await withDb(accountDb, (db) async {
      final local = {for (final c in await db.select(db.categories).get()) c.id};
      expect(local, serverCategories);
      expect((await db.select(db.categories).get()).every((c) => c.userId == _user), isTrue);
    });
  });
}
