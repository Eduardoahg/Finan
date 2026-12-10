import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/repository_guard.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/id_generator.dart';
import '../../counterparties/domain/counterparty.dart';
import '../domain/income_source.dart';

class DriftIncomeSourceRepository implements IncomeSourceRepository {
  DriftIncomeSourceRepository(this._db, this._clock, this._ids, this._counterparties);

  final AppDatabase _db;
  final Clock _clock;
  final IdGenerator _ids;
  final CounterpartyRepository _counterparties;

  @override
  Stream<List<IncomeSource>> watchAll({bool includeArchived = false}) {
    final s = _db.incomeSources;
    final c = _db.counterparties;
    final query = _db.select(s).join([leftOuterJoin(c, c.id.equalsExp(s.defaultPayerId))])
      ..where(s.deletedAt.isNull())
      ..orderBy([OrderingTerm.asc(s.name)]);
    if (!includeArchived) query.where(s.isArchived.equals(false));
    return query.watch().map(
      (rows) => [for (final row in rows) _map(row.readTable(s), row.readTableOrNull(c)?.name)],
    );
  }

  static IncomeSource _map(IncomeSourceRow r, String? payerName) => IncomeSource(
    id: r.id,
    name: r.name,
    kind: IncomeSourceKind.values.byName(r.kind),
    defaultPayerId: r.defaultPayerId,
    defaultPayerName: payerName,
    defaultAccountId: r.defaultAccountId,
    defaultCategoryId: r.defaultCategoryId,
    notes: r.notes,
    isArchived: r.isArchived,
  );

  @override
  Future<Result<IncomeSource>> save(IncomeSource input) =>
      guardStorage('incomeSource.save', () async {
        final notes = input.notes?.trim();
        final payer = input.defaultPayerName?.trim();
        final source = input.copyWith(
          name: input.name.trim(),
          notes: (notes == null || notes.isEmpty) ? null : notes,
          defaultPayerName: (payer == null || payer.isEmpty) ? null : payer,
        );
        final errors = IncomeSourceValidator.validate(source);
        if (errors.isNotEmpty) return Err(ValidationFailure(errors));

        return _db.transaction(() async {
          final payerName = source.defaultPayerName;
          final payerId = payerName == null
              ? null
              : await _counterparties.findOrCreate(payerName, CounterpartyType.payer);
          final now = _clock.nowUtcMs();
          final companion = IncomeSourcesCompanion(
            name: Value(source.name),
            kind: Value(source.kind.name),
            defaultPayerId: Value(payerId),
            defaultAccountId: Value(source.defaultAccountId),
            defaultCategoryId: Value(source.defaultCategoryId),
            notes: Value(source.notes),
            isArchived: Value(source.isArchived),
            updatedAt: Value(now),
            syncState: const Value(1),
          );
          if (source.id.isEmpty) {
            final created = source.copyWith(id: _ids.next(), defaultPayerId: payerId);
            await _db
                .into(_db.incomeSources)
                .insert(companion.copyWith(id: Value(created.id), createdAt: Value(now)));
            return Ok(created);
          }
          final count = await (_db.update(
            _db.incomeSources,
          )..where((x) => x.id.equals(source.id) & x.deletedAt.isNull())).write(companion);
          return count == 0
              ? const Err(NotFoundFailure())
              : Ok(source.copyWith(defaultPayerId: payerId));
        });
      });

  @override
  Future<Result<void>> setArchived(String id, {required bool archived}) =>
      guardStorage('incomeSource.archive', () async {
        final count =
            await (_db.update(
              _db.incomeSources,
            )..where((x) => x.id.equals(id) & x.deletedAt.isNull())).write(
              IncomeSourcesCompanion(
                isArchived: Value(archived),
                updatedAt: Value(_clock.nowUtcMs()),
                syncState: const Value(1),
              ),
            );
        return count == 0 ? const Err(NotFoundFailure()) : const Ok(null);
      });
}
