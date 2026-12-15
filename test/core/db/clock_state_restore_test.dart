import 'dart:io';

import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/seed.dart';
import 'package:finan_app/core/sync/sync_meta_keys.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('opening the database restores the skew and the stamp high-water mark first', () async {
    final dir = Directory.systemTemp.createTempSync('finan_clock_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/db.sqlite');

    final first = AppDatabase(NativeDatabase(file), seeder: const Seeder.none());
    await first
        .into(first.appMeta)
        .insert(AppMetaCompanion.insert(key: SyncMetaKeys.clockSkewMs, value: '1234'));
    await first
        .into(first.appMeta)
        .insert(AppMetaCompanion.insert(key: SyncMetaKeys.stampHighWaterMs, value: '99999'));
    await first.close();

    final skew = ClockSkew();
    final second = AppDatabase(NativeDatabase(file), seeder: const Seeder.none())
      ..clockState = skew;
    // Any statement waits for the open, which restores before running it.
    await second.select(second.accounts).get();
    expect(skew.ms, 1234);
    expect(skew.highWaterMs, 99999);
    expect(skew.stamp(0), 100000);
    await second.close();
  });
}
