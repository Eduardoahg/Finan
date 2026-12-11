import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/accounts/providers.dart';
import 'package:finan_app/features/savings/domain/savings_profile.dart';
import 'package:finan_app/features/savings/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../loans/data/loan_fixture.dart' show ok;

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late String accountId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(overrides: [appDatabaseProvider.overrideWithValue(db)]);
    final account = ok(
      await container
          .read(accountRepositoryProvider)
          .save(
            Account(
              id: '',
              name: 'Ahorro',
              type: AccountType.savings,
              currencyCode: 'DOP',
              openingBalanceMinor: 1000000,
              openingDate: DateTime(2026, 1, 1),
            ),
          ),
    );
    accountId = account.id;
    ok(
      await container
          .read(savingsRepositoryProvider)
          .saveProfile(
            SavingsProfileDraft(
              accountId: accountId,
              institution: SavingsInstitution.bank,
              kind: SavingsKind.demand,
              compounding: Compounding.monthly,
              initialRateBp: 600,
              initialRateFrom: '2026-01-01',
            ),
          ),
    );
    // Keep the auto-dispose stream providers alive while the test reads.
    container
      ..listen(savingsProfileProvider(accountId), (_, _) {})
      ..listen(savingsRatesProvider(accountId), (_, _) {})
      ..listen(accountProvider(accountId), (_, _) {});
    await container.read(savingsProfileProvider(accountId).future);
    await container.read(savingsRatesProvider(accountId).future);
    await container.read(accountProvider(accountId).future);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  List<int> months(int contribution, int? custom) => [
    for (final r in container.read(savingsProjectionProvider(accountId, contribution, custom)))
      r.months,
  ];

  test('projection horizons: fixed four plus a distinct custom one', () {
    expect(months(0, null), [3, 6, 12, 24]);
    expect(months(0, 18), [3, 6, 12, 24, 18]);
    expect(months(0, 12), [3, 6, 12, 24]);
    expect(months(0, 600), [3, 6, 12, 24, 600]);
  });

  test('out-of-range custom months are ignored, never thrown', () {
    expect(months(0, 0), [3, 6, 12, 24]);
    expect(months(0, -5), [3, 6, 12, 24]);
    expect(months(0, 601), [3, 6, 12, 24]);
  });

  test('a monthly contribution raises the projected balance', () {
    final base = container.read(savingsProjectionProvider(accountId, 0, null));
    final more = container.read(savingsProjectionProvider(accountId, 50000, null));
    expect(more.first.balanceMinor, greaterThan(base.first.balanceMinor));
    expect(base.first.interestNetMinor, greaterThan(0));
  });

  test('auto-renew certificate projects past its first maturity', () async {
    Future<String> certificate({required bool autoRenew}) async {
      final account = ok(
        await container
            .read(accountRepositoryProvider)
            .save(
              Account(
                id: '',
                name: 'Certificado',
                type: AccountType.savings,
                currencyCode: 'DOP',
                openingBalanceMinor: 1000000,
                openingDate: DateTime(2020, 1, 1),
              ),
            ),
      );
      ok(
        await container
            .read(savingsRepositoryProvider)
            .saveProfile(
              SavingsProfileDraft(
                accountId: account.id,
                institution: SavingsInstitution.bank,
                kind: SavingsKind.certificate,
                compounding: Compounding.atMaturity,
                startOn: '2020-01-01',
                termMonths: 12,
                autoRenew: autoRenew,
                payout: CertificatePayout.reinvest,
                initialRateBp: 600,
                initialRateFrom: '2020-01-01',
              ),
            ),
      );
      container
        ..listen(savingsProfileProvider(account.id), (_, _) {})
        ..listen(savingsRatesProvider(account.id), (_, _) {})
        ..listen(accountProvider(account.id), (_, _) {});
      await container.read(savingsProfileProvider(account.id).future);
      await container.read(savingsRatesProvider(account.id).future);
      await container.read(accountProvider(account.id).future);
      return account.id;
    }

    final plain = await certificate(autoRenew: false);
    final renewed = await certificate(autoRenew: true);
    final plainRows = container.read(savingsProjectionProvider(plain, 0, null));
    final renewedRows = container.read(savingsProjectionProvider(renewed, 0, null));
    expect(plainRows.last.interestNetMinor, 0);
    expect(renewedRows.last.interestNetMinor, greaterThan(0));
  });
}
