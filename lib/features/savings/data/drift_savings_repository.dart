import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/repository_guard.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/id_generator.dart';
import '../../accounts/domain/account.dart';
import '../../loans/data/interest_category.dart';
import '../domain/interest_engine.dart';
import '../domain/savings_profile.dart';
import '../domain/savings_repository.dart';
import '../domain/savings_validator.dart';

const _noProfile = NotFoundFailure('Esta cuenta no tiene rendimiento configurado');

class DriftSavingsRepository implements SavingsRepository {
  DriftSavingsRepository(this._db, this._clock, this._ids);

  final AppDatabase _db;
  final Clock _clock;
  final IdGenerator _ids;

  // ---------------------------------------------------------------- reads

  @override
  Stream<SavingsProfile?> watchProfile(String accountId) {
    final p = _db.savingsProfiles;
    return (_db.select(p)..where((x) => x.accountId.equals(accountId) & x.deletedAt.isNull()))
        .watchSingleOrNull()
        .map((r) => r == null ? null : _mapProfile(r));
  }

  @override
  Stream<List<SavingsProfile>> watchProfiles() {
    final p = _db.savingsProfiles;
    return (_db.select(p)
          ..where((x) => x.deletedAt.isNull())
          ..orderBy([(x) => OrderingTerm.asc(x.createdAt), (x) => OrderingTerm.asc(x.id)]))
        .watch()
        .map((rows) => [for (final r in rows) _mapProfile(r)]);
  }

  @override
  Stream<List<SavingsRate>> watchRates(String accountId) {
    final r = _db.savingsRates;
    return (_db.select(r)
          ..where((x) => x.accountId.equals(accountId) & x.deletedAt.isNull())
          ..orderBy([(x) => OrderingTerm.asc(x.effectiveOn)]))
        .watch()
        .map((rows) => [for (final row in rows) _mapRate(row)]);
  }

  SavingsProfile _mapProfile(SavingsProfileRow r) => SavingsProfile(
    id: r.id,
    accountId: r.accountId,
    institution: SavingsInstitution.values.byName(r.institution),
    kind: SavingsKind.values.byName(r.kind),
    compounding: Compounding.values.byName(r.compounding),
    dayCount: r.dayCount,
    withholdingBp: r.withholdingBp,
    lockedUntil: r.lockedUntil,
    startOn: r.startOn,
    termMonths: r.termMonths,
    maturityOn: r.maturityOn,
    autoRenew: r.autoRenew,
    payout: r.payout == null ? null : CertificatePayout.values.byName(r.payout!),
    payoutAccountId: r.payoutAccountId,
    earlyPenaltyBp: r.earlyPenaltyBp,
  );

  SavingsRate _mapRate(SavingsRateRow r) => SavingsRate(
    id: r.id,
    accountId: r.accountId,
    rateBp: r.rateBp,
    effectiveOn: r.effectiveOn,
  );

  @override
  Stream<AccountActivity> watchActivity(String accountId, {required String from}) => _db
      // Any query works as a trigger: the stream re-runs when a table it
      // "reads from" changes.
      .customSelect(
        'SELECT 1',
        readsFrom: {_db.accounts, _db.transactions, _db.savingsProfiles, _db.categories},
      )
      .watch()
      .asyncMap((_) => _loadActivity(accountId, from));

  Future<AccountActivity> _loadActivity(String accountId, String from) async {
    final account = await (_db.select(
      _db.accounts,
    )..where((a) => a.id.equals(accountId) & a.deletedAt.isNull())).getSingleOrNull();
    if (account == null) {
      return const AccountActivity(openingBalanceMinor: 0, changes: [], realInterestByMonth: {});
    }

    var opening = 0;
    final changes = <BalanceChange>[];
    void apply(String date, int delta) {
      if (delta == 0) return;
      if (date.compareTo(from) < 0) {
        opening += delta;
      } else {
        changes.add((date: date, deltaMinor: delta));
      }
    }

    apply(account.openingDate, account.openingBalanceMinor);
    final t = _db.transactions;
    final rows =
        await (_db.select(t)..where(
              (x) =>
                  x.deletedAt.isNull() &
                  (x.accountId.equals(accountId) |
                      (x.toAccountId.equals(accountId) & x.kind.equals('transfer'))),
            ))
            .get();
    for (final r in rows) {
      // Same signs as the account balance query.
      if (r.accountId == accountId) {
        apply(r.occurredOn, switch (r.kind) {
          'income' => r.amountMinor,
          'expense' || 'transfer' => -r.amountMinor,
          _ => r.amountMinor,
        });
      }
      if (r.kind == 'transfer' && r.toAccountId == accountId) {
        apply(r.occurredOn, r.toAmountMinor ?? 0);
      }
    }

    return AccountActivity(
      openingBalanceMinor: opening,
      changes: changes,
      realInterestByMonth: await _realInterest(accountId, from),
    );
  }

  /// Σ income in the interest category by month. A certificate that pays
  /// out to another account is read from that account.
  Future<Map<String, int>> _realInterest(String accountId, String from) async {
    final categoryId = await InterestCategory.find(_db, 'income');
    if (categoryId == null) return const {};
    final profile = await (_db.select(
      _db.savingsProfiles,
    )..where((p) => p.accountId.equals(accountId) & p.deletedAt.isNull())).getSingleOrNull();
    final payoutId = profile?.payout == 'account' ? profile?.payoutAccountId : null;
    final rows = await _db
        .customSelect(
          'SELECT substr(occurred_on, 1, 7) AS month, SUM(amount_minor) AS total '
          'FROM transactions '
          "WHERE deleted_at IS NULL AND kind = 'income' AND account_id = ?1 "
          'AND category_id = ?2 AND occurred_on >= ?3 GROUP BY month',
          variables: [
            Variable.withString(payoutId ?? accountId),
            Variable.withString(categoryId),
            Variable.withString(from),
          ],
          readsFrom: {_db.transactions},
        )
        .get();
    return {for (final r in rows) r.read<String>('month'): r.read<int>('total')};
  }

  // --------------------------------------------------------------- writes

  @override
  Future<Result<String>> interestCategoryId() => guardStorage(
    'savings.interestCategoryId',
    () => _db.transaction<Result<String>>(
      () async => Ok(await InterestCategory.findOrCreate(_db, _ids, 'income', _clock.nowUtcMs())),
    ),
  );

  @override
  Future<Result<SavingsProfile>> saveProfile(SavingsProfileDraft d) =>
      guardStorage('savings.saveProfile', () async {
        return _db.transaction<Result<SavingsProfile>>(() async {
          final account = await (_db.select(
            _db.accounts,
          )..where((a) => a.id.equals(d.accountId) & a.deletedAt.isNull())).getSingleOrNull();
          if (account == null) return const Err(NotFoundFailure('No se encontró la cuenta'));

          final errors = SavingsValidator.validate(
            d,
            accountType: AccountType.values.byName(account.type),
            accountOpeningDate: account.openingDate,
          );
          if (errors.isNotEmpty) return Err(ValidationFailure(errors));

          final isCertificate = d.kind == SavingsKind.certificate;
          final payoutId = isCertificate && d.payout == CertificatePayout.account
              ? d.payoutAccountId
              : null;
          if (payoutId != null) {
            final payout = await (_db.select(
              _db.accounts,
            )..where((a) => a.id.equals(payoutId) & a.deletedAt.isNull())).getSingleOrNull();
            if (payout == null) {
              return const Err(
                ValidationFailure({'payoutAccount': 'La cuenta de pago no existe'}),
              );
            }
            if (payout.currencyCode != account.currencyCode) {
              return const Err(
                ValidationFailure({
                  'payoutAccount': 'La cuenta de pago debe estar en la moneda del certificado',
                }),
              );
            }
          }

          final maturityOn = isCertificate ? addMonthsClamped(d.startOn!, d.termMonths!) : null;
          final lockedUntil = isCertificate
              ? maturityOn
              : (d.kind == SavingsKind.programmed ? d.lockedUntil : null);
          final now = _clock.nowUtcMs();
          final existing = await (_db.select(
            _db.savingsProfiles,
          )..where((p) => p.accountId.equals(d.accountId) & p.deletedAt.isNull())).getSingleOrNull();

          final String id;
          if (existing == null) {
            id = _ids.next();
            await _db
                .into(_db.savingsProfiles)
                .insert(
                  SavingsProfilesCompanion.insert(
                    id: id,
                    createdAt: now,
                    updatedAt: now,
                    accountId: d.accountId,
                    institution: d.institution.name,
                    kind: d.kind.name,
                    compounding: d.compounding.name,
                    dayCount: Value(d.dayCount),
                    withholdingBp: Value(d.withholdingBp),
                    lockedUntil: Value(lockedUntil),
                    startOn: Value(isCertificate ? d.startOn : null),
                    termMonths: Value(isCertificate ? d.termMonths : null),
                    maturityOn: Value(maturityOn),
                    autoRenew: Value(isCertificate ? (d.autoRenew ?? false) : null),
                    payout: Value(
                      isCertificate ? (d.payout ?? CertificatePayout.reinvest).name : null,
                    ),
                    payoutAccountId: Value(payoutId),
                    earlyPenaltyBp: Value(isCertificate ? (d.earlyPenaltyBp ?? 0) : null),
                  ),
                );
            await _insertRate(d.accountId, d.initialRateBp, d.initialRateFrom, now);
          } else {
            id = existing.id;
            await (_db.update(_db.savingsProfiles)..where((p) => p.id.equals(id))).write(
              SavingsProfilesCompanion(
                institution: Value(d.institution.name),
                kind: Value(d.kind.name),
                compounding: Value(d.compounding.name),
                dayCount: Value(d.dayCount),
                withholdingBp: Value(d.withholdingBp),
                lockedUntil: Value(lockedUntil),
                startOn: Value(isCertificate ? d.startOn : null),
                termMonths: Value(isCertificate ? d.termMonths : null),
                maturityOn: Value(maturityOn),
                autoRenew: Value(isCertificate ? (d.autoRenew ?? false) : null),
                payout: Value(isCertificate ? (d.payout ?? CertificatePayout.reinvest).name : null),
                payoutAccountId: Value(payoutId),
                earlyPenaltyBp: Value(isCertificate ? (d.earlyPenaltyBp ?? 0) : null),
                updatedAt: Value(now),
                syncState: const Value(1),
              ),
            );
          }
          final row = await (_db.select(
            _db.savingsProfiles,
          )..where((p) => p.id.equals(id))).getSingle();
          return Ok(_mapProfile(row));
        });
      });

  Future<SavingsRate> _insertRate(String accountId, int rateBp, String effectiveOn, int now) async {
    final id = _ids.next();
    await _db
        .into(_db.savingsRates)
        .insert(
          SavingsRatesCompanion.insert(
            id: id,
            createdAt: now,
            updatedAt: now,
            accountId: accountId,
            rateBp: rateBp,
            effectiveOn: effectiveOn,
          ),
        );
    return SavingsRate(id: id, accountId: accountId, rateBp: rateBp, effectiveOn: effectiveOn);
  }

  @override
  Future<Result<void>> deleteProfile(String accountId) =>
      guardStorage('savings.deleteProfile', () async {
        return _db.transaction<Result<void>>(() async {
          final now = _clock.nowUtcMs();
          final deleted =
              await (_db.update(
                _db.savingsProfiles,
              )..where((p) => p.accountId.equals(accountId) & p.deletedAt.isNull())).write(
                SavingsProfilesCompanion(
                  deletedAt: Value(now),
                  updatedAt: Value(now),
                  syncState: const Value(1),
                ),
              );
          if (deleted == 0) return const Err(_noProfile);
          await (_db.update(
            _db.savingsRates,
          )..where((r) => r.accountId.equals(accountId) & r.deletedAt.isNull())).write(
            SavingsRatesCompanion(
              deletedAt: Value(now),
              updatedAt: Value(now),
              syncState: const Value(1),
            ),
          );
          return const Ok(null);
        });
      });

  @override
  Future<Result<SavingsRate>> addRate(
    String accountId, {
    required int rateBp,
    required String effectiveOn,
  }) => guardStorage('savings.addRate', () async {
    final errors = <String, String>{};
    if (rateBp < 0 || rateBp > SavingsValidator.maxRateBp) {
      errors['rate'] = 'La tasa debe estar entre 0 y 1000 %';
    }
    if (!SavingsValidator.isDate(effectiveOn)) {
      errors['rateFrom'] = 'Fecha de vigencia no válida';
    }
    if (errors.isNotEmpty) return Err(ValidationFailure(errors));
    return _db.transaction<Result<SavingsRate>>(() async {
      final profile = await (_db.select(
        _db.savingsProfiles,
      )..where((p) => p.accountId.equals(accountId) & p.deletedAt.isNull())).getSingleOrNull();
      if (profile == null) return const Err(_noProfile);
      final same =
          await (_db.select(_db.savingsRates)..where(
                (r) =>
                    r.accountId.equals(accountId) &
                    r.effectiveOn.equals(effectiveOn) &
                    r.deletedAt.isNull(),
              ))
              .getSingleOrNull();
      if (same != null) {
        return const Err(ValidationFailure({'rateFrom': 'Ya hay una tasa desde esa fecha'}));
      }
      return Ok(await _insertRate(accountId, rateBp, effectiveOn, _clock.nowUtcMs()));
    });
  });

  @override
  Future<Result<void>> deleteRate(String rateId) => guardStorage('savings.deleteRate', () async {
    return _db.transaction<Result<void>>(() async {
      final rate = await (_db.select(
        _db.savingsRates,
      )..where((r) => r.id.equals(rateId) & r.deletedAt.isNull())).getSingleOrNull();
      if (rate == null) return const Err(NotFoundFailure('No se encontró la tasa'));
      final live =
          await (_db.select(_db.savingsRates)..where(
                (r) => r.accountId.equals(rate.accountId) & r.deletedAt.isNull(),
              ))
              .get();
      if (live.length <= 1) {
        return const Err(ValidationFailure({'rate': 'La cuenta debe conservar al menos una tasa'}));
      }
      final now = _clock.nowUtcMs();
      await (_db.update(_db.savingsRates)..where((r) => r.id.equals(rateId))).write(
        SavingsRatesCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
          syncState: const Value(1),
        ),
      );
      return const Ok(null);
    });
  });
}
