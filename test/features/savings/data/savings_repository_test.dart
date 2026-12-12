import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/accounts/data/drift_account_repository.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/accounts/domain/account_repository.dart';
import 'package:finan_app/features/loans/data/interest_category.dart';
import 'package:finan_app/features/savings/data/drift_savings_repository.dart';
import 'package:finan_app/features/savings/domain/interest_comparison.dart';
import 'package:finan_app/features/savings/domain/interest_engine.dart';
import 'package:finan_app/features/savings/domain/rate_schedule.dart';
import 'package:finan_app/features/savings/domain/savings_profile.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../loans/data/loan_fixture.dart' show FakeClock, ok;

void main() {
  late AppDatabase db;
  late DriftSavingsRepository repo;
  late DriftAccountRepository accounts;
  late IdGenerator ids;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    ids = IdGenerator();
    final clock = FakeClock(DateTime(2026, 12, 10, 9));
    accounts = DriftAccountRepository(db, clock, ids);
    repo = DriftSavingsRepository(db, clock, ids);
  });
  tearDown(() => db.close());

  Future<Account> newAccount({
    AccountType type = AccountType.savings,
    int opening = 1000000,
    DateTime? openingDate,
    String currency = 'DOP',
  }) async => ok(
    await accounts.save(
      Account(
        id: '',
        name: 'Ahorro',
        type: type,
        currencyCode: currency,
        openingBalanceMinor: opening,
        openingDate: openingDate ?? DateTime(2026, 1, 1),
      ),
    ),
  );

  SavingsProfileDraft draft(
    String accountId, {
    SavingsKind kind = SavingsKind.demand,
    Compounding compounding = Compounding.monthly,
    String from = '2026-01-01',
    int rate = 650,
    String? startOn,
    int? termMonths,
    CertificatePayout? payout,
    String? payoutAccountId,
  }) => SavingsProfileDraft(
    accountId: accountId,
    institution: SavingsInstitution.bank,
    kind: kind,
    compounding: compounding,
    startOn: startOn,
    termMonths: termMonths,
    payout: payout,
    payoutAccountId: payoutAccountId,
    initialRateBp: rate,
    initialRateFrom: from,
  );

  Future<int> txCount() async => (await db.select(db.transactions).get()).length;

  Future<void> income(String accountId, int amount, String on, {String? categoryId}) => db
      .into(db.transactions)
      .insert(
        TransactionsCompanion.insert(
          id: ids.next(),
          createdAt: 1,
          updatedAt: 1,
          kind: 'income',
          occurredAt: 1,
          occurredOn: on,
          accountId: accountId,
          amountMinor: amount,
          currencyCode: 'DOP',
          fxRateE8: 100000000,
          baseAmountMinor: amount,
          categoryId: Value(categoryId),
        ),
      );

  test('saveProfile creates profile and first rate at initialRateFrom', () async {
    final acc = await newAccount();
    final before = await txCount();
    final p = ok(await repo.saveProfile(draft(acc.id, from: '2026-01-01')));
    expect(p.accountId, acc.id);
    expect(p.maturityOn, isNull);
    expect(await repo.watchProfile(acc.id).first, p);
    final rates = await repo.watchRates(acc.id).first;
    expect(rates, hasLength(1));
    expect(rates.single.rateBp, 650);
    expect(rates.single.effectiveOn, '2026-01-01');
    expect(await txCount(), before);
  });

  test('certificate computes maturityOn and locks until it', () async {
    final acc = await newAccount();
    final p = ok(
      await repo.saveProfile(
        draft(
          acc.id,
          kind: SavingsKind.certificate,
          compounding: Compounding.atMaturity,
          startOn: '2026-01-31',
          termMonths: 1,
        ),
      ),
    );
    expect(p.maturityOn, '2026-02-28');
    expect(p.lockedUntil, '2026-02-28');
    expect(p.autoRenew, isFalse);
    expect(p.payout, CertificatePayout.reinvest);
    expect(p.earlyPenaltyBp, 0);
  });

  test('second saveProfile updates the same profile', () async {
    final acc = await newAccount();
    final first = ok(await repo.saveProfile(draft(acc.id)));
    final second = ok(await repo.saveProfile(draft(acc.id, compounding: Compounding.quarterly)));
    expect(second.id, first.id);
    expect(second.compounding, Compounding.quarterly);
    expect(await repo.watchProfiles().first, hasLength(1));
    expect(await repo.watchRates(acc.id).first, hasLength(1));
  });

  test('validation failures and non-savings accounts', () async {
    final checking = await newAccount(type: AccountType.checking);
    final r = await repo.saveProfile(draft(checking.id));
    expect(((r as Err).failure as ValidationFailure).fieldErrors.keys, ['account']);
    final missing = await repo.saveProfile(draft('nope'));
    expect((missing as Err).failure, isA<NotFoundFailure>());
  });

  test('addRate with a repeated date is rejected, new date is kept sorted', () async {
    final acc = await newAccount();
    ok(await repo.saveProfile(draft(acc.id)));
    final before = await txCount();
    final dup = await repo.addRate(acc.id, rateBp: 700, effectiveOn: '2026-01-01');
    expect(((dup as Err).failure as ValidationFailure).fieldErrors.keys, ['rateFrom']);
    ok(await repo.addRate(acc.id, rateBp: 500, effectiveOn: '2026-06-01'));
    ok(await repo.addRate(acc.id, rateBp: 400, effectiveOn: '2026-03-01'));
    final rates = await repo.watchRates(acc.id).first;
    expect(rates.map((r) => r.effectiveOn), ['2026-01-01', '2026-03-01', '2026-06-01']);
    final bad = await repo.addRate(acc.id, rateBp: 100001, effectiveOn: '2026-07-01');
    expect(((bad as Err).failure as ValidationFailure).fieldErrors.keys, ['rate']);
    expect(await txCount(), before);
  });

  test('deleteRate refuses the only rate, otherwise soft deletes', () async {
    final acc = await newAccount();
    ok(await repo.saveProfile(draft(acc.id)));
    final before = await txCount();
    final only = (await repo.watchRates(acc.id).first).single;
    expect((await repo.deleteRate(only.id) as Err).failure, isA<ValidationFailure>());
    final second = ok(await repo.addRate(acc.id, rateBp: 500, effectiveOn: '2026-06-01'));
    ok(await repo.deleteRate(second.id));
    expect(await repo.watchRates(acc.id).first, hasLength(1));
    final row = await (db.select(db.savingsRates)..where((r) => r.id.equals(second.id))).getSingle();
    expect(row.deletedAt, isNotNull);
    // The freed date can be used again.
    ok(await repo.addRate(acc.id, rateBp: 450, effectiveOn: '2026-06-01'));
    expect(await txCount(), before);
  });

  test('deleteProfile soft deletes profile and rates, and can be recreated', () async {
    final acc = await newAccount();
    ok(await repo.saveProfile(draft(acc.id)));
    final before = await txCount();
    ok(await repo.deleteProfile(acc.id));
    expect(await repo.watchProfile(acc.id).first, isNull);
    expect(await repo.watchRates(acc.id).first, isEmpty);
    expect(await repo.watchProfiles().first, isEmpty);
    final rows = await db.select(db.savingsProfiles).get();
    expect(rows.single.deletedAt, isNotNull);
    expect((await repo.deleteProfile(acc.id) as Err).failure, isA<NotFoundFailure>());
    ok(await repo.saveProfile(draft(acc.id)));
    expect(await repo.watchProfiles().first, hasLength(1));
    expect(await txCount(), before);
  });

  test('payout account must exist', () async {
    final acc = await newAccount();
    final r = await repo.saveProfile(
      draft(
        acc.id,
        kind: SavingsKind.certificate,
        compounding: Compounding.atMaturity,
        startOn: '2026-01-01',
        termMonths: 12,
        payout: CertificatePayout.account,
        payoutAccountId: 'ghost',
      ),
    );
    expect(((r as Err).failure as ValidationFailure).fieldErrors.keys, ['payoutAccount']);
  });

  test('payout account must be in the certificate currency', () async {
    final acc = await newAccount();
    final usd = await newAccount(currency: 'USD', opening: 0);
    final r = await repo.saveProfile(
      draft(
        acc.id,
        kind: SavingsKind.certificate,
        compounding: Compounding.atMaturity,
        startOn: '2026-01-01',
        termMonths: 12,
        payout: CertificatePayout.account,
        payoutAccountId: usd.id,
      ),
    );
    expect(((r as Err).failure as ValidationFailure).fieldErrors.keys, ['payoutAccount']);
    expect(await db.select(db.savingsProfiles).get(), isEmpty);
  });

  group('account delete', () {
    test('soft-deletes the savings profile and its rates', () async {
      final acc = await newAccount(opening: 0);
      ok(await repo.saveProfile(draft(acc.id)));
      ok(await repo.addRate(acc.id, rateBp: 700, effectiveOn: '2026-06-01'));
      ok(await accounts.delete(acc.id));
      expect((await db.select(db.savingsProfiles).get()).single.deletedAt, isNotNull);
      final rates = await db.select(db.savingsRates).get();
      expect(rates, hasLength(2));
      expect(rates.every((r) => r.deletedAt != null), isTrue);
      expect(await repo.watchProfiles().first, isEmpty);
    });

    test('refuses deleting the payout account of a live certificate', () async {
      final cert = await newAccount();
      final pay = await newAccount(opening: 0);
      ok(
        await repo.saveProfile(
          draft(
            cert.id,
            kind: SavingsKind.certificate,
            compounding: Compounding.atMaturity,
            startOn: '2026-01-01',
            termMonths: 12,
            payout: CertificatePayout.account,
            payoutAccountId: pay.id,
          ),
        ),
      );
      final r = await accounts.delete(pay.id);
      expect(((r as Err).failure as ValidationFailure).fieldErrors.keys, [
        AccountDeleteRefusal.paysCertificateInterest,
      ]);
      expect(await accounts.watchAccount(pay.id).first, isNotNull);

      // Once the certificate account (and its profile) is gone, it can go.
      ok(await accounts.delete(cert.id));
      ok(await accounts.delete(pay.id));
    });
  });

  group('watchActivity', () {
    test('opening balance includes earlier movements; changes are the later ones', () async {
      final acc = await newAccount(opening: 100000);
      final other = await newAccount(opening: 0);
      await income(acc.id, 5000, '2026-03-10');
      await income(acc.id, 7000, '2026-07-05');
      await db
          .into(db.transactions)
          .insert(
            TransactionsCompanion.insert(
              id: ids.next(),
              createdAt: 1,
              updatedAt: 1,
              kind: 'transfer',
              occurredAt: 1,
              occurredOn: '2026-08-01',
              accountId: acc.id,
              amountMinor: 2000,
              currencyCode: 'DOP',
              toAccountId: Value(other.id),
              toAmountMinor: const Value(2000),
              toCurrencyCode: const Value('DOP'),
              fxRateE8: 100000000,
              baseAmountMinor: 2000,
            ),
          );
      final a = await repo.watchActivity(acc.id, from: '2026-07-01').first;
      expect(a.openingBalanceMinor, 105000);
      expect(a.changes.map((c) => (c.date, c.deltaMinor)).toSet(), {
        ('2026-07-05', 7000),
        ('2026-08-01', -2000),
      });
      final b = await repo.watchActivity(other.id, from: '2026-07-01').first;
      expect(b.openingBalanceMinor, 0);
      expect(b.changes.map((c) => (c.date, c.deltaMinor)), [('2026-08-01', 2000)]);
    });

    test('an account opened after from adds its opening balance as a change', () async {
      final acc = await newAccount(opening: 50000, openingDate: DateTime(2026, 9, 1));
      final a = await repo.watchActivity(acc.id, from: '2026-07-01').first;
      expect(a.openingBalanceMinor, 0);
      expect(a.changes.map((c) => (c.date, c.deltaMinor)), [('2026-09-01', 50000)]);
    });

    test('real interest sums income in the interest category by month', () async {
      final acc = await newAccount();
      final cat = await InterestCategory.findOrCreate(db, ids, 'income', 1);
      final otherCat = await InterestCategory.findOrCreate(db, ids, 'expense', 1);
      await income(acc.id, 1000, '2026-08-31', categoryId: cat);
      await income(acc.id, 500, '2026-08-15', categoryId: cat);
      await income(acc.id, 900, '2026-09-30', categoryId: cat);
      await income(acc.id, 777, '2026-09-10'); // no category
      await income(acc.id, 111, '2026-09-11', categoryId: otherCat);
      await income(acc.id, 333, '2026-06-30', categoryId: cat); // before from
      final a = await repo.watchActivity(acc.id, from: '2026-07-01').first;
      expect(a.realInterestByMonth, {'2026-08': 1500, '2026-09': 900});
    });

    test('certificate paying to an account reads real interest from that account', () async {
      final cert = await newAccount();
      final pay = await newAccount(opening: 0);
      ok(
        await repo.saveProfile(
          draft(
            cert.id,
            kind: SavingsKind.certificate,
            compounding: Compounding.atMaturity,
            startOn: '2026-01-01',
            termMonths: 12,
            payout: CertificatePayout.account,
            payoutAccountId: pay.id,
          ),
        ),
      );
      final cat = await InterestCategory.findOrCreate(db, ids, 'income', 1);
      await income(pay.id, 4000, '2026-10-31', categoryId: cat);
      await income(cert.id, 999, '2026-10-31', categoryId: cat);
      final a = await repo.watchActivity(cert.id, from: '2026-07-01').first;
      expect(a.realInterestByMonth, {'2026-10': 4000});
    });

    test('re-emits when a transaction is added', () async {
      final acc = await newAccount();
      final stream = repo.watchActivity(acc.id, from: '2026-07-01');
      final seen = expectLater(
        stream.map((a) => a.changes.length),
        emitsInOrder([0, 1]),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await income(acc.id, 100, '2026-08-01');
      await seen;
    });
  });

  test('profile + comparison end to end shows estimates and recorded interest', () async {
    final acc = await newAccount(opening: 1000000);
    final p = ok(await repo.saveProfile(draft(acc.id, rate: 600)));
    final rates = RateSchedule(await repo.watchRates(acc.id).first);
    final cat = await InterestCategory.findOrCreate(db, ids, 'income', 1);
    await income(acc.id, 4650, '2026-07-31', categoryId: cat);
    final from = InterestComparison.fromDate(today: '2026-12-10');
    final activity = await repo.watchActivity(acc.id, from: from).first;
    final rows = InterestComparison.lastMonths(
      activity: activity,
      rates: rates,
      terms: InterestTerms.of(p),
      today: '2026-12-10',
    );
    expect(rows, hasLength(6));
    expect(rows.every((r) => r.estimatedNetMinor > 0), isTrue);
    expect(rows.first.realMinor, 4650);
    // Real interest raised the balance after July, so August earns more.
    expect(rows[1].estimatedNetMinor, greaterThan(rows[0].estimatedNetMinor));
  });

  test('interestCategoryId creates the income interest category once', () async {
    final first = ok(await repo.interestCategoryId());
    expect(await InterestCategory.find(db, 'income'), first);
    expect(ok(await repo.interestCategoryId()), first);
    expect(await InterestCategory.find(db, 'expense'), isNull);
  });
}
