import 'package:finan_app/features/appearance/data/appearance_store.dart';
import 'package:finan_app/features/appearance/domain/appearance.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../core/supabase/memory_key_value_store.dart';

void main() {
  late MemoryKeyValueStore memory;
  late AppearanceStore store;
  setUp(() => store = AppearanceStore(memory = MemoryKeyValueStore()));

  test('the copy of this device survives a restart', () async {
    final look = Appearance.original
        .copyWith(accent: 'berry')
        .toggled(HomeSection.insights)
        .moved(HomeSection.month, up: true);
    await store.write(look);
    expect(await store.read(), look);
    expect(look.sections.take(2), [HomeSection.month, HomeSection.netWorth]);
    expect(look.visible, isNot(contains(HomeSection.insights)));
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

  test('a failing store does not throw', () async {
    memory.broken = true;
    expect(await store.read(), Appearance.original);
    await store.write(Appearance.original);
  });

  test('a text longer than the server takes is not a look', () {
    final long = '{"accent":"teal","x":"${'x' * Appearance.maxEncodedLength}"}';
    expect(Appearance.tryDecode(long), isNull);
    final biggest = Appearance.original.copyWith(
      accent: 'a' * 64,
      hidden: HomeSection.values.toSet(),
    );
    expect(biggest.encode().length, lessThan(Appearance.maxEncodedLength));
    expect(Appearance.tryDecode(biggest.encode()), biggest);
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
