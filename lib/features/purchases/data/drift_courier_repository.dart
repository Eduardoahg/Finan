import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/repository_guard.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/id_generator.dart';
import '../domain/courier.dart';

class DriftCourierRepository implements CourierRepository {
  DriftCourierRepository(this._db, this._clock, this._ids);

  final AppDatabase _db;
  final Clock _clock;
  final IdGenerator _ids;

  @override
  Stream<List<Courier>> watchAll() {
    final query = _db.select(_db.couriers)
      ..where((c) => c.deletedAt.isNull())
      ..orderBy([(c) => OrderingTerm.asc(c.name)]);
    return query.watch().map((rows) => [for (final r in rows) _map(r)]);
  }

  static Courier _map(CourierRow r) => Courier(
    id: r.id,
    name: r.name,
    currencyCode: r.currencyCode,
    perLbMinor: r.perLbMinor,
    fixedFeeMinor: r.fixedFeeMinor,
  );

  Future<Map<String, String>> _errors(Courier c) async {
    final base = await (_db.select(_db.userSettings)..limit(1)).getSingle();
    return CourierValidator.validate(c, baseCurrency: base.baseCurrency);
  }

  @override
  Future<Result<Courier>> create(Courier input) => guardStorage('courier.create', () async {
    final courier = input.copyWith(name: input.name.trim(), id: _ids.next());
    final errors = await _errors(courier);
    if (errors.isNotEmpty) return Err(ValidationFailure(errors));
    final now = _clock.nowUtcMs();
    await _db
        .into(_db.couriers)
        .insert(
          CouriersCompanion.insert(
            id: courier.id,
            createdAt: now,
            updatedAt: now,
            name: courier.name,
            currencyCode: courier.currencyCode,
            perLbMinor: courier.perLbMinor,
            fixedFeeMinor: courier.fixedFeeMinor,
          ),
        );
    return Ok(courier);
  });

  @override
  Future<Result<Courier>> update(Courier input) => guardStorage('courier.update', () async {
    final courier = input.copyWith(name: input.name.trim());
    final errors = await _errors(courier);
    if (errors.isNotEmpty) return Err(ValidationFailure(errors));
    final count =
        await (_db.update(
          _db.couriers,
        )..where((c) => c.id.equals(courier.id) & c.deletedAt.isNull())).write(
          CouriersCompanion(
            name: Value(courier.name),
            currencyCode: Value(courier.currencyCode),
            perLbMinor: Value(courier.perLbMinor),
            fixedFeeMinor: Value(courier.fixedFeeMinor),
            updatedAt: Value(_clock.nowUtcMs()),
            syncState: const Value(1),
          ),
        );
    return count == 0 ? const Err(NotFoundFailure()) : Ok(courier);
  });

  @override
  Future<Result<void>> delete(String id) => guardStorage('courier.delete', () async {
    final now = _clock.nowUtcMs();
    final count =
        await (_db.update(
          _db.couriers,
        )..where((c) => c.id.equals(id) & c.deletedAt.isNull())).write(
          CouriersCompanion(
            deletedAt: Value(now),
            updatedAt: Value(now),
            syncState: const Value(1),
          ),
        );
    return count == 0 ? const Err(NotFoundFailure()) : const Ok(null);
  });
}
