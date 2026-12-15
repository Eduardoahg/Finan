import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/db/local_database_store.dart';
import 'package:finan_app/core/db/seed.dart';
import 'package:finan_app/core/utils/deterministic_ids.dart';
import 'package:finan_app/features/auth/domain/auth_state.dart';
import 'package:finan_app/features/auth/providers.dart';
import 'package:finan_app/features/sync/domain/setup_outcome.dart';
import 'package:finan_app/features/sync/providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../features/sync/data/account_database_bootstrap_test.dart' show MemRegistry;
import '../sync/fake_sync_remote.dart';

AuthState _in(String id) => AuthState.signedIn(email: '$id@x.test', userId: id);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late StreamController<AuthState> auth;
  late Directory dir;
  late List<String> opened;
  late List<bool> seeded;
  late FakeSyncRemote remote;
  late ProviderContainer container;

  setUp(() {
    auth = StreamController<AuthState>();
    dir = Directory.systemTemp.createTempSync('finan_db_test');
    opened = [];
    seeded = [];
    remote = FakeSyncRemote();
    container = ProviderContainer(
      overrides: [
        cloudEnabledProvider.overrideWithValue(true),
        authStateProvider.overrideWith((ref) => auth.stream),
        syncRemoteProvider.overrideWithValue(remote),
        deviceRegistryProvider.overrideWithValue(MemRegistry()),
        databaseOpenerProvider.overrideWithValue((name, seeder) {
          opened.add(name);
          seeded.add(seeder.seeds);
          return AppDatabase(NativeDatabase(File('${dir.path}/$name.sqlite')), seeder: seeder);
        }),
      ],
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => dir.path,
    );
    container
      ..listen(sessionUserIdProvider, (_, _) {})
      ..listen(currentAccountSetupProvider, (_, _) {});
  });

  tearDown(() async {
    container.dispose();
    await auth.close();
    await Future<void>.delayed(const Duration(milliseconds: 200));
    try {
      dir.deleteSync(recursive: true);
    } on FileSystemException {
      // Windows may still hold the file for a moment; the OS temp dir is cleaned later.
    }
  });

  Future<void> emit(AuthState s) async {
    auth.add(s);
    await Future<void>.delayed(Duration.zero);
    if (s case AuthSignedIn(:final userId)) {
      expect(await container.read(accountSetupProvider(userId).future), isA<SetupReady>());
    }
  }

  test('signed-in user gets their own database and switching users swaps it', () async {
    await emit(_in('user-a'));
    final dbA = container.read(appDatabaseProvider);
    expect(opened.last, 'finan_user-a');
    await dbA.customStatement("UPDATE user_settings SET base_currency = 'EUR'");

    await emit(_in('user-b'));
    final dbB = container.read(appDatabaseProvider);
    expect(dbB, isNot(same(dbA)));
    // A's handle was closed on the switch.
    await expectLater(dbA.select(dbA.userSettings).get(), throwsA(anything));
    expect(opened.last, 'finan_user-b');
    final b = await dbB.select(dbB.userSettings).getSingle();
    expect(b.baseCurrency, 'DOP');

    await emit(_in('user-a'));
    final again = container.read(appDatabaseProvider);
    expect(again, isNot(same(dbA)));
    final a = await again.select(again.userSettings).getSingle();
    expect(a.baseCurrency, 'EUR');
  });

  test('seeded settings use the deterministic id of the user', () async {
    await emit(_in('user-a'));
    final db = container.read(appDatabaseProvider);
    final row = await db.select(db.userSettings).getSingle();
    expect(row.id, DeterministicIds.userSettings('user-a'));
    expect(row.userId, 'user-a');
  });

  test('the account database opens only once prepared, and never seeds it', () async {
    remote.failOnCall(1);
    auth.add(_in('user-c'));
    await Future<void>.delayed(Duration.zero);
    expect(
      await container.read(accountSetupProvider('user-c').future),
      isA<SetupNeedsConnection>(),
    );
    expect(() => container.read(appDatabaseProvider), throwsA(isA<Exception>()));
    expect(opened, isEmpty);

    container.invalidate(accountSetupProvider('user-c'));
    expect(await container.read(accountSetupProvider('user-c').future), isA<SetupReady>());
    final db = container.read(appDatabaseProvider);
    expect(opened.last, 'finan_user-c');
    expect(seeded.last, isFalse, reason: 'the setup seeded it; the app open never does');
    expect(await db.select(db.categories).get(), isNotEmpty);
  });

  test('no session with cloud on throws', () async {
    await emit(const AuthState.local());
    expect(() => container.read(appDatabaseProvider), throwsA(isA<Exception>()));
  });

  test('hasData is false for a database that did not exist', () async {
    expect(await LocalDatabaseStore().hasData('finan_never_created'), isFalse);
  });

  test(
    'hasData is true for a database with a user_settings row; delete removes the file',
    () async {
      final seeded = AppDatabase(
        NativeDatabase(File('${dir.path}/finan_x.sqlite')),
        seeder: const Seeder(userId: 'x'),
      );
      await seeded.select(seeded.userSettings).get();
      await seeded.close();
      final store = LocalDatabaseStore();
      expect(await store.hasData('finan_x'), isTrue);
      await store.delete('finan_x');
      expect(File('${dir.path}/finan_x.sqlite').existsSync(), isFalse);
      expect(await store.hasData('finan_x'), isFalse);
    },
  );

  test('a database first opened with Seeder.none is seeded by the next real open', () async {
    final file = File('${dir.path}/finan_y.sqlite');
    final empty = AppDatabase(NativeDatabase(file), seeder: const Seeder.none());
    expect(await empty.select(empty.userSettings).get(), isEmpty);
    await empty.close();

    final db = AppDatabase(NativeDatabase(file), seeder: const Seeder(userId: 'y'));
    final settings = await db.select(db.userSettings).getSingle();
    expect(settings.id, DeterministicIds.userSettings('y'));
    final categories = (await db.select(db.categories).get()).length;
    expect(categories, greaterThan(0));
    await db.close();

    final again = AppDatabase(NativeDatabase(file), seeder: const Seeder(userId: 'y'));
    expect((await again.select(again.userSettings).get()).length, 1);
    expect((await again.select(again.categories).get()).length, categories);
    await again.close();
  });
}
