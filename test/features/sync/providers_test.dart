import 'dart:async';

import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/db/seed.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/features/auth/domain/auth_state.dart';
import 'package:finan_app/features/auth/providers.dart';
import 'package:finan_app/features/sync/domain/setup_outcome.dart';
import 'package:finan_app/features/sync/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../core/sync/fake_sync_remote.dart';
import '../auth/fake_auth_repository.dart';

/// Holds the first remote call of a cycle until [release].
class GatedRemote extends FakeSyncRemote {
  GatedRemote() : super(userId: 'u1');

  final gate = Completer<void>();

  void release() => gate.complete();

  @override
  Future<int> serverNowMs() async {
    await gate.future;
    return super.serverNowMs();
  }
}

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory(), seeder: const Seeder.none()));
  tearDown(() => db.close());

  ProviderContainer container({
    required bool cloud,
    required Future<SetupOutcome> Function() setup,
    GatedRemote? remote,
  }) {
    final c = ProviderContainer(
      overrides: [
        cloudEnabledProvider.overrideWithValue(cloud),
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        connectivityMonitorProvider.overrideWithValue(null),
        authStateProvider.overrideWith(
          (ref) => Stream.value(const AuthState.signedIn(email: 'a@x.test', userId: 'u1')),
        ),
        appDatabaseProvider.overrideWithValue(db),
        clockSkewProvider.overrideWithValue(ClockSkew()),
        accountSetupProvider.overrideWith((ref, userId) => setup()),
        syncRemoteProvider.overrideWithValue(remote ?? GatedRemote()),
      ],
    );
    addTearDown(c.dispose);
    c
      ..listen(sessionUserIdProvider, (_, _) {})
      ..listen(currentAccountSetupProvider, (_, _) {})
      ..listen(firstPullDoneProvider, (_, _) {});
    return c;
  }

  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 20));

  /// The first test of a file runs cold: a fixed wait is not always enough.
  Future<void> engineReady(ProviderContainer c) async {
    for (var i = 0; i < 250 && c.read(syncEngineProvider) == null; i++) {
      await settle();
    }
  }

  test('cloud off: generators may run at once and there is no engine', () async {
    final c = container(cloud: false, setup: () async => const SetupNeedsConnection());
    expect(c.read(firstPullDoneProvider), isTrue);
    expect(c.read(syncEngineProvider), isNull);
  });

  test('not prepared: no engine and generators wait', () async {
    final c = container(cloud: true, setup: () async => const SetupNeedsConnection());
    await settle();
    expect(c.read(syncEngineProvider), isNull);
    expect(c.read(firstPullDoneProvider), isFalse);
  });

  test('ready: generators wait for the first sync cycle of the session to end', () async {
    final remote = GatedRemote();
    final c = container(cloud: true, setup: () async => const SetupReady(), remote: remote);
    await engineReady(c);
    expect(c.read(syncEngineProvider), isNotNull);
    expect(c.read(firstPullDoneProvider), isFalse);

    remote.release();
    await settle();
    expect(c.read(firstPullDoneProvider), isTrue);
  });

  test('the engine shares the app clock skew', () async {
    final c = container(cloud: true, setup: () async => const SetupReady());
    await engineReady(c);
    final skew = c.read(clockSkewProvider);
    final remote = c.read(syncRemoteProvider) as GatedRemote;
    final engine = c.read(syncEngineProvider)!;
    remote.server.clock = () => DateTime.now().toUtc().millisecondsSinceEpoch + 3600000;
    remote.release();
    await engine.syncOnce();
    expect(skew.ms, greaterThan(3500000));
  });
}
