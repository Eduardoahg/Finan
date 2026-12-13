import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/settings/data/drift_settings_repository.dart';
import 'package:finan_app/features/settings/domain/customs_settings.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../loans/data/loan_fixture.dart' show FakeClock, ok;

Map<String, String> fieldErrors<T>(Result<T> r) =>
    ((r as Err<T>).failure as ValidationFailure).fieldErrors;

void main() {
  late AppDatabase db;
  late DriftSettingsRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftSettingsRepository(db, FakeClock(DateTime(2026, 12, 12, 9)));
  });
  tearDown(() => db.close());

  test('customs settings default to 200.00 USD, 18 %, 20 % and save', () async {
    final defaults = await repo.getCustoms();
    expect(defaults.thresholdUsdMinor, 20000);
    expect(defaults.itbisBp, 1800);
    expect(defaults.dutyBp, 2000);

    ok(
      await repo.saveCustoms(
        const CustomsSettings(thresholdUsdMinor: 15000, itbisBp: 1850, dutyBp: 0),
      ),
    );
    final saved = await repo.watchCustoms().first;
    expect(saved.thresholdUsdMinor, 15000);
    expect(saved.itbisBp, 1850);
    expect(saved.dutyBp, 0);
    // Other settings stay intact.
    expect((await repo.get()).baseCurrency, 'DOP');
  });

  test('rejects rates outside 0..10000 bp and a negative threshold', () async {
    expect(
      fieldErrors(
        await repo.saveCustoms(
          const CustomsSettings(thresholdUsdMinor: -1, itbisBp: 10001, dutyBp: -1),
        ),
      ).keys,
      containsAll(['thresholdUsdMinor', 'itbisBp', 'dutyBp']),
    );
    ok(
      await repo.saveCustoms(
        const CustomsSettings(thresholdUsdMinor: 0, itbisBp: 10000, dutyBp: 0),
      ),
    );
    expect((await repo.getCustoms()).itbisBp, 10000);
  });
}
