import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/repository_guard.dart';
import '../../../core/money/currency.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/id_generator.dart';
import '../domain/exchange_rate.dart';

class DriftExchangeRateRepository implements ExchangeRateRepository {
  DriftExchangeRateRepository(this._db, this._clock, this._ids);

  final AppDatabase _db;
  final Clock _clock;
  final IdGenerator _ids;

  static ExchangeRate _map(ExchangeRateRow r) => ExchangeRate(
    id: r.id,
    fromCurrency: r.fromCurrency,
    toCurrency: r.toCurrency,
    rateE8: r.rateE8,
    effectiveOn: LocalDates.parse(r.effectiveOn),
    source: r.source,
  );

  @override
  Stream<List<ExchangeRate>> watchHistory({String? currency}) {
    final q = _db.select(_db.exchangeRates)
      ..where((x) => x.deletedAt.isNull())
      ..orderBy([(x) => OrderingTerm.desc(x.effectiveOn), (x) => OrderingTerm.desc(x.createdAt)])
      ..limit(500);
    if (currency != null) {
      q.where((x) => x.fromCurrency.equals(currency) | x.toCurrency.equals(currency));
    }
    return q.watch().map((rows) => rows.map(_map).toList(growable: false));
  }

  @override
  Stream<Map<String, int>> watchLatestToBase(String baseCurrency) {
    // Rows are ordered newest first, so the first one per currency wins.
    final q = _db.select(_db.exchangeRates)
      ..where((x) => x.deletedAt.isNull() & x.toCurrency.equals(baseCurrency))
      ..orderBy([(x) => OrderingTerm.desc(x.effectiveOn), (x) => OrderingTerm.desc(x.createdAt)]);
    return q.watch().map((rows) {
      final today = LocalDates.format(_clock.now());
      final latest = <String, int>{};
      final upcoming = <String, ExchangeRateRow>{};
      for (final r in rows) {
        if (r.effectiveOn.compareTo(today) <= 0) {
          latest.putIfAbsent(r.fromCurrency, () => r.rateE8);
        } else if (upcoming[r.fromCurrency]?.effectiveOn != r.effectiveOn) {
          upcoming[r.fromCurrency] = r;
        }
      }
      // A currency with only future rates uses the nearest one.
      for (final r in upcoming.values) {
        latest.putIfAbsent(r.fromCurrency, () => r.rateE8);
      }
      return latest;
    });
  }

  @override
  Future<Result<ExchangeRate>> add({
    required String fromCurrency,
    required String toCurrency,
    required int rateE8,
    required DateTime effectiveOn,
  }) => guardStorage('fx.add', () async {
    final errors = <String, String>{};
    if (!Currency.isSupported(fromCurrency)) errors['from'] = 'Moneda no soportada';
    if (!Currency.isSupported(toCurrency)) errors['to'] = 'Moneda no soportada';
    if (fromCurrency == toCurrency) errors['to'] = 'Elige dos monedas distintas';
    if (rateE8 <= 0) errors['rate'] = 'La tasa debe ser mayor que cero';
    if (errors.isNotEmpty) return Err(ValidationFailure(errors));

    final now = _clock.nowUtcMs();
    final rate = ExchangeRate(
      id: _ids.next(),
      fromCurrency: fromCurrency,
      toCurrency: toCurrency,
      rateE8: rateE8,
      effectiveOn: effectiveOn,
    );
    await _db
        .into(_db.exchangeRates)
        .insert(
          ExchangeRatesCompanion.insert(
            id: rate.id,
            createdAt: now,
            updatedAt: now,
            fromCurrency: fromCurrency,
            toCurrency: toCurrency,
            rateE8: rateE8,
            effectiveOn: LocalDates.format(effectiveOn),
          ),
        );
    return Ok(rate);
  });

  @override
  Future<Result<void>> delete(String id) => guardStorage('fx.delete', () async {
    final now = _clock.nowUtcMs();
    final count =
        await (_db.update(
          _db.exchangeRates,
        )..where((x) => x.id.equals(id) & x.deletedAt.isNull())).write(
          ExchangeRatesCompanion(
            deletedAt: Value(now),
            updatedAt: Value(now),
            syncState: const Value(1),
          ),
        );
    return count == 0 ? const Err(NotFoundFailure()) : const Ok(null);
  });
}
