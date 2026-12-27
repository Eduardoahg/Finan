import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/settings/data/drift_settings_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../loans/data/loan_fixture.dart';

void main() {
  late LoanFixture f;
  late DriftSettingsRepository settings;

  setUp(() {
    f = LoanFixture(DateTime(2026, 12, 10, 8));
    settings = DriftSettingsRepository(f.db, f.clock);
  });

  tearDown(() => f.close());

  Future<void> expectBlocked(String reason) async {
    final result = await settings.setBaseCurrency('USD');
    expect(result, isA<Err<void>>());
    final failure = (result as Err<void>).failure as ValidationFailure;
    expect(failure.fieldErrors['baseCurrency'], contains(reason));
    expect((await settings.get()).baseCurrency, 'DOP');
  }

  Future<void> insertRule(String accountId, {int? deletedAt}) => f.db.customStatement(
    'INSERT INTO recurring_rules (id, created_at, updated_at, deleted_at, name, kind, account_id, '
    'amount_minor, currency_code, frequency, interval, start_on, mode) '
    "VALUES ('r', 1, 1, ?, 'Internet', 'expense', ?, 1000, 'DOP', 'monthly', 1, '2026-12-01', 'ask')",
    [deletedAt, accountId],
  );

  test('changes while nothing depends on it', () async {
    await f.newAccount('DOP');
    ok(await settings.setBaseCurrency('USD'));
    expect((await settings.get()).baseCurrency, 'USD');
  });

  test('a loan without movements blocks the change', () async {
    ok(await f.repo.create(f.draft()));
    expect(await f.allTransactions(), isEmpty);
    await expectBlocked('préstamos');
  });

  test('an online purchase blocks the change', () async {
    await f.db
        .into(f.db.onlinePurchases)
        .insert(
          OnlinePurchasesCompanion.insert(
            id: 'p',
            createdAt: 1,
            updatedAt: 1,
            name: 'Audífonos',
            orderedOn: '2026-12-01',
            baseCurrency: 'DOP',
            priceUsdMinor: 1000,
            shippingUsdMinor: 0,
            weightTenthsLb: 10,
            dutyBp: 0,
            itbisBp: 0,
            thresholdUsdMinor: 20000,
            fxRateE8: 6000000000,
            estProductMinor: 60000,
            estCourierMinor: 0,
            estTaxesMinor: 0,
            estTotalMinor: 60000,
          ),
        );
    await expectBlocked('compras');
  });

  test('a recurring rule blocks the change, a deleted one does not', () async {
    final account = await f.newAccount('DOP');
    await insertRule(account.id);
    await expectBlocked('recurrencias');
    await f.db.customStatement('UPDATE recurring_rules SET deleted_at = 2');
    ok(await settings.setBaseCurrency('USD'));
  });
}
