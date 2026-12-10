import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/id_generator.dart';
import '../domain/counterparty.dart';

class DriftCounterpartyRepository implements CounterpartyRepository {
  DriftCounterpartyRepository(this._db, this._clock, this._ids);

  final AppDatabase _db;
  final Clock _clock;
  final IdGenerator _ids;

  @override
  Stream<List<Counterparty>> watchAll({CounterpartyType? type}) {
    final query = _db.select(_db.counterparties)
      ..where((c) => c.deletedAt.isNull())
      ..orderBy([(c) => OrderingTerm.asc(c.name)]);
    if (type != null) query.where((c) => c.type.equals(type.name));
    return query.watch().map(
      (rows) => [
        for (final r in rows)
          Counterparty(id: r.id, name: r.name, type: CounterpartyType.values.byName(r.type)),
      ],
    );
  }

  @override
  Future<String> findOrCreate(String name, CounterpartyType type) async {
    final clean = name.trim();
    final existing =
        await (_db.select(_db.counterparties)
              ..where(
                (c) =>
                    c.deletedAt.isNull() &
                    c.type.equals(type.name) &
                    c.name.lower().equals(clean.toLowerCase()),
              )
              ..limit(1))
            .getSingleOrNull();
    if (existing != null) return existing.id;

    final now = _clock.nowUtcMs();
    final id = _ids.next();
    await _db
        .into(_db.counterparties)
        .insert(
          CounterpartiesCompanion.insert(
            id: id,
            createdAt: now,
            updatedAt: now,
            name: clean,
            type: type.name,
          ),
        );
    return id;
  }
}
