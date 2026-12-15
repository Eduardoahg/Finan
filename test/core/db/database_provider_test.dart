import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/db/local_database_store.dart';
import 'package:finan_app/core/utils/deterministic_ids.dart';
import 'package:finan_app/features/auth/domain/auth_state.dart';
import 'package:finan_app/features/auth/providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

AuthState _in(String id) => AuthState.signedIn(email: '$id@x.test', userId: id);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late StreamController<AuthState> auth;
  late Directory dir;
  late List<String> opened;
  late ProviderContainer container;

  setUp(() {
    auth = StreamController<AuthState>();
    dir = Directory.systemTemp.createTempSync('finan_db_test');
    opened = [];
    container = ProviderContainer(
      overrides: [
        cloudEnabledProvider.overrideWithValue(true),
        authStateProvider.overrideWith((ref) => auth.stream),
        databaseOpenerProvider.overrideWithValue(
          (name, seeder) {
            opened.add(name);
            return AppDatabase(NativeDatabase(File('${dir.path}/$name.sqlite')), seeder: seeder);
          },
        ),
      ],
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => dir.path,
    );
    container.listen(sessionUserIdProvider, (_, _) {});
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
  }

  test('signed-in user gets their own database and switching users swaps it', () async {
    await emit(_in('user-a'));
    final dbA = container.read(appDatabaseProvider);
    expect(opened, ['finan_user-a']);
    await dbA.customStatement("UPDATE user_settings SET base_currency = 'EUR'");

    await emit(_in('user-b'));
    final dbB = container.read(appDatabaseProvider);
    expect(dbB, isNot(same(dbA)));
    expect(opened, ['finan_user-a', 'finan_user-b']);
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

  test('no session with cloud on throws', () async {
    await emit(const AuthState.local());
    expect(() => container.read(appDatabaseProvider), throwsA(isA<Exception>()));
  });

  test('hasData is false for a database that did not exist', () async {
    expect(await LocalDatabaseStore().hasData('finan_never_created'), isFalse);
  }, skip: false);
}
