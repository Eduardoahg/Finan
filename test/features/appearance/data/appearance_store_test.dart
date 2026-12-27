import 'package:finan_app/features/appearance/data/appearance_store.dart';
import 'package:finan_app/features/appearance/domain/appearance.dart';
import 'package:finan_app/features/appearance/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../core/supabase/memory_key_value_store.dart';

void main() {
  late MemoryKeyValueStore memory;
  late AppearanceStore store;
  setUp(() => store = AppearanceStore(memory = MemoryKeyValueStore()));

  test('accent, order and hidden cards survive a restart', () async {
    final c = ProviderContainer(overrides: [appearanceStoreProvider.overrideWithValue(store)]);
    addTearDown(c.dispose);
    c.read(appearanceSettingsProvider.notifier)
      ..setAccent('berry')
      ..toggle(HomeSection.insights)
      ..move(HomeSection.month, up: true);
    await pumpEventQueue();

    final look = await store.read();
    expect(look, c.read(appearanceSettingsProvider));
    expect(look.accent, 'berry');
    expect(look.sections.take(2), [HomeSection.month, HomeSection.netWorth]);
    expect(look.visible, isNot(contains(HomeSection.insights)));

    c.read(appearanceSettingsProvider.notifier).reset();
    await pumpEventQueue();
    expect(await memory.read(AppearanceStore.key), isNull);
    expect(await store.read(), Appearance.original);
  });

  test('damaged or foreign data gives a usable look', () async {
    for (final raw in ['', '{', '[]', '7', '{"accent":3,"sections":"x","hidden":{}}']) {
      await memory.write(AppearanceStore.key, raw);
      expect(await store.read(), Appearance.original, reason: raw);
    }
    await memory.write(
      AppearanceStore.key,
      '{"accent":"teal","sections":["recent","recent","nope",4,"month"],"hidden":["nope","week"]}',
    );
    final look = await store.read();
    expect(look.accent, 'teal');
    expect(look.sections, unorderedEquals(HomeSection.values));
    expect(
      look.sections.indexOf(HomeSection.recent),
      lessThan(look.sections.indexOf(HomeSection.month)),
    );
    expect(look.hidden, {HomeSection.week});
  });

  test('a failing store neither throws nor undoes the choice', () async {
    memory.broken = true;
    expect(await store.read(), Appearance.original);
    final c = ProviderContainer(overrides: [appearanceStoreProvider.overrideWithValue(store)]);
    addTearDown(c.dispose);
    c.read(appearanceSettingsProvider.notifier).setAccent('ocean');
    await pumpEventQueue();
    expect(c.read(appearanceSettingsProvider).accent, 'ocean');
  });

  test('moving past the ends changes nothing', () {
    const look = Appearance.original;
    expect(look.moved(HomeSection.values.first, up: true), look);
    expect(look.moved(HomeSection.values.last, up: false), look);
    expect(look.toggled(HomeSection.month).toggled(HomeSection.month), look);
  });

  test('a card this version adds goes after the one it follows', () {
    final saved = [
      for (final s in HomeSection.values.reversed)
        if (s != HomeSection.inbox) s,
    ];
    final all = Appearance.complete(saved);
    expect(all, hasLength(HomeSection.values.length));
    expect(all.indexOf(HomeSection.inbox), all.indexOf(HomeSection.byType) + 1);
  });
}
