import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/db/seed.dart';
import 'package:finan_app/core/sync/sync_engine.dart';
import 'package:finan_app/core/sync/sync_remote.dart';
import 'package:finan_app/core/sync/sync_report.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/features/auth/data/gateway_auth_repository.dart';
import 'package:finan_app/features/auth/domain/auth_state.dart';
import 'package:finan_app/features/auth/providers.dart';
import 'package:finan_app/features/sync/data/supabase_sync_remote.dart';
import 'package:finan_app/features/sync/domain/setup_outcome.dart';
import 'package:finan_app/features/sync/presentation/sync_scheduler.dart';
import 'package:finan_app/features/sync/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;

import '../../../core/sync/fake_sync_remote.dart';
import '../../../core/sync/sync_test_helpers.dart';
import '../../auth/fake_auth_gateway.dart';
import '../../auth/fake_auth_repository.dart';
import '../data/account_database_bootstrap_test.dart' show MemRegistry;
import '../fake_local_database_store.dart';

const _ok = SyncReport(pushed: 0, pulled: 0, rejected: 0, completed: true);

SyncReport _failed(SyncFailure failure) =>
    SyncReport(pushed: 0, pulled: 0, rejected: 0, completed: false, failure: failure);

/// Stand-in for the engine: counts cycles and answers with [next].
class _Cycles {
  int calls = 0;
  int pending = 0;
  SyncReport next = _ok;
  // Closed by the test teardown registered in [scheduler].
  // ignore: close_sinks
  final changes = StreamController<void>.broadcast();
  final reports = <SyncReport>[];

  Future<SyncReport> sync() async {
    calls++;
    return next;
  }

  SyncScheduler scheduler({bool foreground = true}) {
    final s = SyncScheduler(
      sync: sync,
      pendingRows: () async => {
        for (var i = 0; i < pending; i++) (table: 'accounts', id: '$i', updatedAt: 1),
      },
      localChanges: changes.stream,
      foreground: foreground,
      onReport: reports.add,
    );
    addTearDown(s.dispose);
    addTearDown(changes.close);
    return s;
  }
}

void main() {
  group('timing (fake clock)', () {
    testWidgets('a cycle runs at start, and 3 s after the last local change', (tester) async {
      final c = _Cycles();
      c.scheduler().start();
      await tester.pump();
      expect(c.calls, 1);

      c.changes.add(null);
      await tester.pump(const Duration(seconds: 2));
      c.changes.add(null); // restarts the debounce
      await tester.pump(const Duration(seconds: 2));
      expect(c.calls, 1);
      await tester.pump(const Duration(seconds: 1));
      expect(c.calls, 2);
    });

    testWidgets('every 30 s while in the foreground', (tester) async {
      final c = _Cycles();
      c.scheduler().start();
      await tester.pump();
      expect(c.calls, 1);
      await tester.pump(const Duration(seconds: 29));
      expect(c.calls, 1);
      await tester.pump(const Duration(seconds: 1));
      expect(c.calls, 2);
      await tester.pump(const Duration(seconds: 30));
      expect(c.calls, 3);
    });

    testWidgets('nothing runs in the background; coming back runs a cycle', (tester) async {
      final c = _Cycles();
      final s = c.scheduler()..start();
      await tester.pump();
      expect(c.calls, 1);

      c.changes.add(null);
      await tester.pump(const Duration(seconds: 1));
      s.pause(); // the pending debounce is dropped
      c.changes.add(null);
      s.connectivityChanged(false);
      s.connectivityChanged(true);
      await tester.pump(const Duration(minutes: 30));
      expect(c.calls, 1);

      s.resume();
      await tester.pump();
      expect(c.calls, 2);
    });

    testWidgets('a scheduler built in the background waits for the foreground', (tester) async {
      final c = _Cycles();
      final s = c.scheduler(foreground: false)..start();
      await tester.pump(const Duration(minutes: 10));
      expect(c.calls, 0);
      s.resume();
      await tester.pump();
      expect(c.calls, 1);
    });

    testWidgets('failures back off 5 s, 10 s, 20 s… up to 5 min', (tester) async {
      final c = _Cycles()..next = _failed(SyncFailure.network);
      c.scheduler().start();
      await tester.pump();
      expect(c.calls, 1);

      for (final (wait, total) in [(5, 2), (10, 3), (20, 4), (40, 5), (80, 6), (160, 7)]) {
        await tester.pump(Duration(seconds: wait - 1));
        expect(c.calls, total - 1, reason: 'before ${wait}s');
        await tester.pump(const Duration(seconds: 1));
        expect(c.calls, total, reason: 'after ${wait}s');
      }
      // 320 s would exceed the cap: the next retry comes after 300 s.
      await tester.pump(const Duration(seconds: 299));
      expect(c.calls, 7);
      await tester.pump(const Duration(seconds: 1));
      expect(c.calls, greaterThanOrEqualTo(8));

      // A success resets the backoff.
      c.next = _ok;
      await tester.pump(const Duration(minutes: 5));
      final settled = c.calls;
      c.next = _failed(SyncFailure.network);
      c.changes.add(null);
      await tester.pump(const Duration(seconds: 3));
      expect(c.calls, settled + 1);
      await tester.pump(const Duration(seconds: 5));
      expect(c.calls, settled + 2);
    });

    testWidgets('an unexpected failure backs off instead of spinning', (tester) async {
      final c = _Cycles()..next = _failed(SyncFailure.unexpected);
      c.scheduler().start();
      await tester.pump(const Duration(seconds: 4));
      expect(c.calls, 1);
      await tester.pump(const Duration(seconds: 1));
      expect(c.calls, 2);
    });

    testWidgets('a cycle that throws counts as a failure', (tester) async {
      var calls = 0;
      final s = SyncScheduler(
        sync: () async {
          calls++;
          throw StateError('boom');
        },
        pendingRows: () async => const {},
        localChanges: const Stream.empty(),
      );
      addTearDown(s.dispose);
      s.start();
      await tester.pump();
      expect(calls, 1);
      await tester.pump(const Duration(seconds: 5));
      expect(calls, 2);
    });

    testWidgets('the connection coming back runs a cycle at once', (tester) async {
      final c = _Cycles();
      final s = c.scheduler()..start();
      await tester.pump();
      expect(c.calls, 1);
      s.connectivityChanged(true); // already online: nothing
      await tester.pump();
      expect(c.calls, 1);
      s.connectivityChanged(false);
      await tester.pump();
      s.connectivityChanged(true);
      await tester.pump();
      expect(c.calls, 2);
    });

    testWidgets('changes left pending after a cycle get a follow-up cycle', (tester) async {
      final c = _Cycles()..pending = 2;
      c.scheduler().start();
      await tester.pump();
      expect(c.calls, 1);
      c.pending = 0;
      await tester.pump(const Duration(seconds: 3));
      expect(c.calls, 2);
      await tester.pump(const Duration(seconds: 29));
      expect(c.calls, 2);
    });

    testWidgets('rows that never settle do not keep the app syncing every 3 s', (tester) async {
      final c = _Cycles()..pending = 1;
      c.scheduler().start();
      await tester.pump();
      for (var i = 0; i < 60 * 60; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      // 3, 6, 12, 24 s, then every 30 s for the rest of the hour.
      expect(c.calls, lessThan(130));
      final settled = c.calls;
      await tester.pump(const Duration(seconds: 30));
      expect(c.calls, settled + 1, reason: 'the period still runs');

      // A change made during a cycle raises the count: upload it soon.
      c.pending = 2;
      while (c.calls == settled + 1) {
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.pump(const Duration(seconds: 3));
      expect(c.calls, settled + 3);
    });

    testWidgets('pending going down keeps the quick follow-up', (tester) async {
      final c = _Cycles()..pending = 5;
      c.scheduler().start();
      await tester.pump();
      for (var left = 4; left >= 0; left--) {
        c.pending = left;
        await tester.pump(const Duration(seconds: 3));
        expect(c.calls, 6 - left);
      }
      await tester.pump(const Duration(seconds: 29));
      expect(c.calls, 6);
    });

    testWidgets('first cycle, running flag and reports', (tester) async {
      final c = _Cycles();
      final s = c.scheduler();
      var firstDone = false;
      unawaited(s.firstCycleDone.then((_) => firstDone = true));
      final running = <bool>[];
      final sub = s.watchRunning().listen(running.add);
      addTearDown(sub.cancel);
      s.start();
      await tester.pump();
      expect(firstDone, isTrue);
      expect(running, [true, false]);
      expect(c.reports, hasLength(1));
      expect(await s.syncNow(), same(_ok));
      expect(c.calls, 2);
    });

    testWidgets('after dispose nothing runs and an in-flight result is dropped', (tester) async {
      final gate = Completer<SyncReport>();
      final reports = <SyncReport>[];
      var calls = 0;
      final s = SyncScheduler(
        sync: () {
          calls++;
          return gate.future;
        },
        pendingRows: () async => const {},
        localChanges: const Stream.empty(),
        onReport: reports.add,
      )..start();
      await tester.pump();
      expect(calls, 1);
      s.dispose();
      gate.complete(_failed(SyncFailure.network));
      await tester.pump(const Duration(minutes: 10));
      expect(reports, isEmpty);
      expect(calls, 1);
    });

    testWidgets('a deleted account is reported even after dispose', (tester) async {
      final gate = Completer<SyncReport>();
      final reports = <SyncReport>[];
      final s = SyncScheduler(
        sync: () => gate.future,
        pendingRows: () async => const {},
        localChanges: const Stream.empty(),
        onReport: reports.add,
      )..start();
      await tester.pump();
      s.dispose();
      gate.complete(
        const SyncReport(
          pushed: 0,
          pulled: 0,
          rejected: 0,
          completed: false,
          failure: SyncFailure.auth,
          accountGone: true,
        ),
      );
      await tester.pump();
      expect(reports.single.accountGone, isTrue);
    });
  });

  group('follow-up of edits made during a cycle (real engine)', () {
    late AppDatabase db;
    late _StuckRemote remote;
    late int cycles;

    Future<void> start(WidgetTester tester) async {
      db = newDevice();
      remote = _StuckRemote();
      cycles = 0;
      remote.duringServerNow = () => cycles++;
      await addAccount(db, 'first');
    }

    Future<void> mount(WidgetTester tester) async {
      final c = ProviderContainer(
        overrides: [
          cloudEnabledProvider.overrideWithValue(true),
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
          authStateProvider.overrideWith(
            (ref) => Stream.value(const AuthState.signedIn(email: 'a@x.test', userId: userId)),
          ),
          connectivityMonitorProvider.overrideWithValue(null),
          clockSkewProvider.overrideWithValue(ClockSkew()),
          appDatabaseProvider.overrideWithValue(db),
          accountSetupProvider.overrideWith((ref, userId) async => const SetupReady()),
          syncRemoteProvider.overrideWithValue(remote),
        ],
      );
      c.listen(syncSchedulerProvider, (_, _) {});
      addTearDown(() async {
        c.dispose();
        await tester.pump(const Duration(seconds: 1));
        await db.close();
      });
    }

    /// Seconds (rounded up) until the next cycle starts.
    Future<int> secondsToNextCycle(WidgetTester tester) async {
      final before = cycles;
      var tenths = 0;
      while (cycles == before && tenths < 4000) {
        await tester.pump(const Duration(milliseconds: 100));
        tenths++;
      }
      return (tenths / 10).ceil();
    }

    /// Runs [edit] once, in the middle of the next cycle.
    void duringNextCycle(Future<void> Function() edit) {
      remote.beforePull = (_) async {
        remote.beforePull = null;
        await edit();
      };
    }

    testWidgets('another row with the same count is uploaded in 3 s every time', (tester) async {
      await start(tester);
      duringNextCycle(() => addAccount(db, 'row-1'));
      await mount(tester);
      await secondsToNextCycle(tester); // the first cycle
      for (var i = 2; i <= 4; i++) {
        duringNextCycle(() => addAccount(db, 'row-$i'));
        expect(await secondsToNextCycle(tester), lessThanOrEqualTo(4), reason: 'cycle $i');
      }
    });

    testWidgets('a stuck row backs off, and editing it again during a cycle ends that', (
      tester,
    ) async {
      await start(tester);
      remote.staleIds.add('first'); // never settles
      await mount(tester);
      await secondsToNextCycle(tester); // the first cycle
      final waits = [for (var i = 0; i < 4; i++) await secondsToNextCycle(tester)];
      expect(waits[0], inInclusiveRange(3, 4));
      expect(waits[1], inInclusiveRange(6, 7));
      expect(waits[2], inInclusiveRange(12, 13));
      expect(waits[3], inInclusiveRange(24, 25));

      duringNextCycle(
        () => (db.update(db.accounts)..where((a) => a.id.equals('first'))).write(
          const AccountsCompanion(name: Value('Edited'), updatedAt: Value(11)),
        ),
      );
      await secondsToNextCycle(tester); // still the long wait; the edit lands in this cycle
      expect(await secondsToNextCycle(tester), lessThanOrEqualTo(4));
    });
  });

  group('providers', () {
    test('built offline, the connection coming back runs a cycle', () async {
      final online = StreamController<bool>.broadcast();
      addTearDown(online.close);
      final ready = Completer<SetupOutcome>();
      final remote = FakeSyncRemote(userId: 'u1');
      final db = AppDatabase(NativeDatabase.memory(), seeder: const Seeder.none());
      addTearDown(db.close);
      final c = ProviderContainer(
        overrides: [
          cloudEnabledProvider.overrideWithValue(true),
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
          authStateProvider.overrideWith(
            (ref) => Stream.value(const AuthState.signedIn(email: 'a@x.test', userId: 'u1')),
          ),
          onlineProvider.overrideWith((ref) => online.stream),
          clockSkewProvider.overrideWithValue(ClockSkew()),
          appDatabaseProvider.overrideWithValue(db),
          accountSetupProvider.overrideWith((ref, userId) => ready.future),
          syncRemoteProvider.overrideWithValue(remote),
        ],
      );
      addTearDown(c.dispose);
      c
        ..listen(onlineProvider, (_, _) {})
        ..listen(syncSchedulerProvider, (_, _) {});
      online.add(false);
      await _until(() => c.read(onlineProvider).value == false);
      expect(c.read(syncSchedulerProvider), isNull);

      remote.failOnCall(1);
      ready.complete(const SetupReady());
      await _until(() => c.read(syncSchedulerProvider)?.running == false);
      expect(remote.calls, 1, reason: 'the first cycle failed and backs off');

      online.add(true);
      // Well before the 5 s backoff retry.
      await _until(() => remote.calls > 1);
      expect(remote.calls, greaterThan(1));
    });

    test('the SDK dropping the session of a deleted account deletes its database', () async {
      final gw = FakeAuthGateway()..setUser((email: 'a@x.test', userId: 'u1'));
      final repo = GatewayAuthRepository(gw);
      addTearDown(repo.dispose);
      final store = FakeLocalDatabaseStore();
      final remote = _RefusedRemote(gw);
      final c = ProviderContainer(
        overrides: [
          cloudEnabledProvider.overrideWithValue(true),
          authRepositoryProvider.overrideWithValue(repo),
          connectivityMonitorProvider.overrideWithValue(null),
          clockSkewProvider.overrideWithValue(ClockSkew()),
          deviceRegistryProvider.overrideWithValue(MemRegistry()),
          localDatabaseStoreProvider.overrideWithValue(store),
          accountSetupProvider.overrideWith((ref, userId) async => const SetupReady()),
          databaseOpenerProvider.overrideWithValue(
            (name, _) => AppDatabase(NativeDatabase.memory(), seeder: const Seeder.none()),
          ),
          syncRemoteProvider.overrideWithValue(remote),
        ],
      );
      addTearDown(c.dispose);
      c
        ..listen(accountGoneCleanupProvider, (_, _) {})
        ..listen(syncSchedulerProvider, (_, _) {});
      await _until(() => store.deleted.isNotEmpty);
      expect(c.read(sessionUserIdProvider), isNull);
      expect(c.read(syncSchedulerProvider), isNull, reason: 'disposed with the session');
      expect(store.deleted, ['finan_u1']);
    });

    test("switching account mid-sync writes nothing into the new account's database", () async {
      final server = FakeSyncServer();
      // Account u1 already has data on the server.
      final seed = newDevice();
      await addAccount(seed, 'a-of-u1');
      await SyncEngine(
        db: seed,
        remote: FakeSyncRemote(server: server, userId: 'u1'),
        userId: 'u1',
        nowMs: () => 1000,
      ).syncOnce();
      await seed.close();

      final dbA = AppDatabase(NativeDatabase.memory(), seeder: const Seeder.none());
      final dbB = AppDatabase(NativeDatabase.memory(), seeder: const Seeder.none());
      addTearDown(dbB.close);
      final gateA = _GatedRemote(server, 'u1');
      final auth = StreamController<AuthState>.broadcast();
      addTearDown(auth.close);

      final c = ProviderContainer(
        overrides: [
          cloudEnabledProvider.overrideWithValue(true),
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
          authStateProvider.overrideWith((ref) => auth.stream),
          connectivityMonitorProvider.overrideWithValue(null),
          clockSkewProvider.overrideWithValue(ClockSkew()),
          accountSetupProvider.overrideWith((ref, userId) async => const SetupReady()),
          databaseOpenerProvider.overrideWithValue((name, _) => name == 'finan_u1' ? dbA : dbB),
          syncRemoteProvider.overrideWith((ref) {
            final user = ref.watch(sessionUserIdProvider);
            return user == 'u1' ? gateA : FakeSyncRemote(server: server, userId: user ?? '');
          }),
        ],
      );
      addTearDown(c.dispose);
      c
        ..listen(syncSchedulerProvider, (_, _) {})
        ..listen(firstPullDoneProvider, (_, _) {});

      auth.add(const AuthState.signedIn(email: 'a@x.test', userId: 'u1'));
      await _until(() => gateA.waiting);
      final first = c.read(syncSchedulerProvider);
      expect(first, isNotNull);
      expect(first!.running, isTrue, reason: "u1's first cycle waits at the gate");
      expect(gateA.waiting, isTrue, reason: 'rows already downloaded, not written yet');

      // Account switch while u1's cycle is in flight.
      auth.add(const AuthState.signedIn(email: 'b@x.test', userId: 'u2'));
      await _settle();
      final second = c.read(syncSchedulerProvider);
      expect(second, isNot(same(first)));
      await second!.firstCycleDone;

      gateA.release();
      await _until(() => !first.running);
      expect(first.running, isFalse, reason: "u1's cycle went on and ended");
      expect(await dbB.select(dbB.accounts).get(), isEmpty);
      expect(c.read(firstPullDoneProvider), isTrue);
      expect(c.read(sessionUserIdProvider), 'u2');
    });
  });
}

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 30));

/// Waits for [condition], at most 3 s: a fixed delay is too short when the
/// whole suite runs in parallel. The expectations that follow judge it.
Future<void> _until(bool Function() condition) async {
  final watch = Stopwatch()..start();
  while (!condition() && watch.elapsed < const Duration(seconds: 3)) {
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

/// Leaves the rows in [staleIds] pending in every cycle: their write is
/// dropped as stale and the server has no row to adopt.
class _StuckRemote extends HookRemote {
  _StuckRemote() : super(server: FakeSyncServer());

  final staleIds = <String>{};

  @override
  Future<List<PushRowResult>> push(String table, List<RemoteRow> rows) async {
    final results = await super.push(table, [
      for (final r in rows)
        if (!staleIds.contains(r['id'])) r,
    ]);
    return [
      ...results,
      for (final r in rows)
        if (staleIds.contains(r['id'])) PushStale(r['id']! as String),
    ];
  }
}

/// The session refresh of the first request is refused because the user was
/// deleted: like the SDK, the session is gone (and the scheduler with it)
/// before the request fails.
class _RefusedRemote extends FakeSyncRemote {
  _RefusedRemote(this._gateway) : super(userId: 'u1');

  final FakeAuthGateway _gateway;

  @override
  Future<int> serverNowMs() async {
    try {
      _gateway.failRefresh(userNotFound);
    } on AuthException catch (e) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
      throw syncAuthExceptionFor(e);
    }
  }
}

/// Holds the download of the accounts, with its rows already read, until
/// [release]: the cycle is in the middle of its writes.
class _GatedRemote extends FakeSyncRemote {
  _GatedRemote(FakeSyncServer server, String user) : super(server: server, userId: user);

  final _gate = Completer<void>();

  bool waiting = false;

  void release() => _gate.complete();

  @override
  Future<List<RemoteRow>> pull(
    String table, {
    required SyncCursor since,
    required int limit,
  }) async {
    final rows = await super.pull(table, since: since, limit: limit);
    if (table == 'accounts' && rows.isNotEmpty) {
      waiting = true;
      await _gate.future;
    }
    return rows;
  }
}
