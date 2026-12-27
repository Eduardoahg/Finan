import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:finan_app/core/db/seed.dart';
import 'package:finan_app/features/appearance/domain/appearance.dart';
import 'package:finan_app/features/settings/data/drift_settings_repository.dart';
import 'package:finan_app/features/settings/domain/app_settings.dart';
import 'package:flutter_test/flutter_test.dart';

import 'sync_test_helpers.dart';
import 'two_devices.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('the look chosen on one device reaches the other; the last one wins', () async {
    final two = TwoDevices(
      DateTime(2040, 12, 10, 9),
      seederA: const Seeder(userId: userId),
      seederB: const Seeder(userId: userId),
    );
    addTearDown(two.close);
    DriftSettingsRepository settings(Device d) => DriftSettingsRepository(d.db, d.clock);
    await two.settle();
    expect((await settings(two.b).get()).appearance, isNull);

    final fromA = Appearance.original
        .copyWith(accent: 'berry')
        .moved(HomeSection.month, up: true)
        .toggled(HomeSection.insights);
    two.at(DateTime(2040, 12, 10, 10));
    ok(await settings(two.a).setAppearance(fromA));
    await two.settle();
    expect((await settings(two.b).get()).appearance, fromA);

    final fromB = fromA.copyWith(accent: 'teal');
    two.at(DateTime(2040, 12, 10, 11));
    ok(await settings(two.b).setAppearance(fromB));
    ok(await settings(two.b).setThemeMode(AppThemeMode.dark));
    await two.settle();
    final a = await settings(two.a).get();
    expect((a.appearance, a.themeMode), (fromB, AppThemeMode.dark));
  });
}
