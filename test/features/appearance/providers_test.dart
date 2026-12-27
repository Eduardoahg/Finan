import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/appearance/data/appearance_store.dart';
import 'package:finan_app/features/appearance/domain/appearance.dart';
import 'package:finan_app/features/appearance/providers.dart';
import 'package:finan_app/features/settings/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../core/supabase/memory_key_value_store.dart';

void main() {
  late AppDatabase db;
  late AppearanceStore store;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    store = AppearanceStore(MemoryKeyValueStore());
  });
  tearDown(() => db.close());

  Future<ProviderContainer> start({Appearance device = Appearance.original}) async {
    final c = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        appearanceStoreProvider.overrideWithValue(store),
        initialAppearanceProvider.overrideWithValue(device),
      ],
    );
    addTearDown(c.dispose);
    c.listen(appearanceSettingsProvider, (_, _) {});
    await c.read(appSettingsProvider.future);
    await pumpEventQueue();
    return c;
  }

  Future<UserSettingsRow> row() => db.select(db.userSettings).getSingle();

  /// What sync does when another device changed the look.
  Future<void> arrives(String? appearance) async {
    await db
        .update(db.userSettings)
        .write(UserSettingsCompanion(appearance: Value(appearance), syncState: const Value(0)));
    await pumpEventQueue();
  }

  test('quick changes are saved for the account and copied to the device', () async {
    final c = await start();
    final notifier = c.read(appearanceSettingsProvider.notifier);
    await Future.wait([
      notifier.setAccent('berry'),
      notifier.toggle(HomeSection.insights),
      notifier.move(HomeSection.month, up: true),
    ]);
    await pumpEventQueue();

    final look = c.read(appearanceSettingsProvider);
    expect(look.accent, 'berry');
    expect(look.sections.first, HomeSection.month);
    expect(look.hidden, {HomeSection.insights});
    final saved = await row();
    expect(Appearance.tryDecode(saved.appearance), look);
    expect(saved.syncState, 1);
    expect(await store.read(), look);
  });

  test('the look of the account wins over the one of the device', () async {
    await arrives(Appearance.original.copyWith(accent: 'plum').encode());
    final c = await start(device: Appearance.original.copyWith(accent: 'ocean'));
    expect(c.read(appearanceSettingsProvider).accent, 'plum');
    expect((await store.read()).accent, 'plum');
  });

  test('without a look in the account the one of the device stays, unsent', () async {
    final device = Appearance.original.copyWith(accent: 'ocean').toggled(HomeSection.insights);
    await arrives(null);
    final c = await start(device: device);
    expect(c.read(appearanceSettingsProvider), device);
    expect((await row()).appearance, isNull);
    expect((await row()).syncState, 0);

    // The first change takes all of it to the account.
    await c.read(appearanceSettingsProvider.notifier).setAccent('teal');
    expect(Appearance.tryDecode((await row()).appearance), device.copyWith(accent: 'teal'));
  });

  test('a change from another device shows at once; damaged data changes nothing', () async {
    final c = await start();
    await arrives(Appearance.original.copyWith(accent: 'indigo').encode());
    expect(c.read(appearanceSettingsProvider).accent, 'indigo');
    for (final raw in ['{', '[]', '"x"', '']) {
      await arrives(raw);
      expect(c.read(appearanceSettingsProvider).accent, 'indigo', reason: raw);
    }
  });

  test('a change that cannot be saved goes back and says so', () async {
    final c = await start();
    await c.read(appearanceSettingsProvider.notifier).setAccent('plum');
    await pumpEventQueue();
    await db.customStatement(
      'CREATE TRIGGER no_write BEFORE UPDATE ON user_settings '
      "BEGIN SELECT RAISE(ABORT, 'no'); END",
    );
    final result = await c.read(appearanceSettingsProvider.notifier).setAccent('ocean');
    expect(result, isA<Err<void>>());
    expect(c.read(appearanceSettingsProvider).accent, 'plum');
    expect((await store.read()).accent, 'plum');
  });
}
