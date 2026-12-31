import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:finan_app/app/app.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/accounts/data/drift_account_repository.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/inbox/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The whole app over an in-memory database, at the window size of a test.
class WideHarness {
  WideHarness(this.tester) {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  }

  final WidgetTester tester;
  final db = AppDatabase(NativeDatabase.memory());
  static const clock = Clock();
  final ids = IdGenerator();

  /// Runs a DB call while pumping the fake clock until it completes.
  Future<T> query<T>(Future<T> Function() body) async {
    T? value;
    var done = false;
    body().then((v) {
      value = v;
      done = true;
    }).ignore();
    for (var i = 0; i < 50 && !done; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(done, isTrue);
    return value as T;
  }

  Future<Account> account(
    String name, {
    int opening = 100000,
    AccountType type = AccountType.checking,
  }) async {
    final saved = await query(
      () => DriftAccountRepository(db, clock, ids).save(
        Account(
          id: '',
          name: name,
          type: type,
          currencyCode: 'DOP',
          openingBalanceMinor: opening,
          openingDate: DateTime(2026),
        ),
      ),
    );
    return saved.valueOrNull!;
  }

  void resize(double width, [double height = 900]) =>
      tester.view.physicalSize = Size(width, height);

  Future<void> mount(double width, {double height = 900, int pending = 0}) async {
    resize(width, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          pendingCountProvider.overrideWith((ref) => Stream.value(pending)),
        ],
        child: const FinanApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  NavigationRail get rail => tester.widget(find.byType(NavigationRail));

  Finder nav(String label) =>
      find.descendant(of: find.byType(NavigationRail), matching: find.text(label));

  Future<void> dispose() async {
    await tester.pumpWidget(const SizedBox());
    await query(() async {
      await db.close();
      return true;
    });
  }
}
