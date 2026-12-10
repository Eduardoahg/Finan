import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/utils/dates.dart';
import '../domain/report_models.dart';

/// Aggregates for reports. Every query is static SQL with bound parameters;
/// transfers and adjustments are always excluded.
class DriftReportsRepository implements ReportsRepository {
  DriftReportsRepository(this._db);

  final AppDatabase _db;

  List<Variable<Object>> _vars(DateRange r) => [
    Variable.withString(LocalDates.format(r.from)),
    Variable.withString(LocalDates.format(r.to)),
  ];

  @override
  Stream<List<MonthTotals>> watchMonthly(DateRange range) => _db
      .customSelect(
        'SELECT substr(occurred_on, 1, 7) AS month, '
        "COALESCE(SUM(CASE WHEN kind = 'income' THEN base_amount_minor END), 0) AS income, "
        "COALESCE(SUM(CASE WHEN kind = 'expense' THEN base_amount_minor END), 0) AS expense "
        'FROM transactions '
        "WHERE deleted_at IS NULL AND kind IN ('income', 'expense') "
        'AND occurred_on BETWEEN ?1 AND ?2 '
        'GROUP BY month ORDER BY month',
        variables: _vars(range),
        readsFrom: {_db.transactions},
      )
      .watch()
      .map(
        (rows) => fillMonths(
          [
            for (final r in rows)
              (
                month: r.read<String>('month'),
                incomeBaseMinor: r.read<int>('income'),
                expenseBaseMinor: r.read<int>('expense'),
              ),
          ],
          range.from,
          range.to,
        ),
      );

  @override
  Stream<List<CategoryTotal>> watchExpenseByCategory(DateRange range) => _db
      .customSelect(
        'SELECT COALESCE(c.parent_id, t.category_id) AS root_id, '
        'SUM(t.base_amount_minor) AS total, COUNT(*) AS n '
        'FROM transactions t LEFT JOIN categories c ON c.id = t.category_id '
        "WHERE t.deleted_at IS NULL AND t.kind = 'expense' "
        'AND t.occurred_on BETWEEN ?1 AND ?2 '
        'GROUP BY root_id ORDER BY total DESC',
        variables: _vars(range),
        readsFrom: {_db.transactions, _db.categories},
      )
      .watch()
      .map(
        (rows) => [
          for (final r in rows)
            (
              categoryId: r.readNullable<String>('root_id'),
              baseMinor: r.read<int>('total'),
              count: r.read<int>('n'),
            ),
        ],
      );

  @override
  Stream<List<SourceTotal>> watchIncomeBySource(DateRange range) => _db
      .customSelect(
        'SELECT income_source_id AS source_id, SUM(base_amount_minor) AS total, COUNT(*) AS n '
        'FROM transactions '
        "WHERE deleted_at IS NULL AND kind = 'income' AND occurred_on BETWEEN ?1 AND ?2 "
        'GROUP BY source_id ORDER BY total DESC',
        variables: _vars(range),
        readsFrom: {_db.transactions},
      )
      .watch()
      .map(
        (rows) => [
          for (final r in rows)
            (
              incomeSourceId: r.readNullable<String>('source_id'),
              baseMinor: r.read<int>('total'),
              count: r.read<int>('n'),
            ),
        ],
      );

  @override
  Stream<List<CurrencyTotal>> watchByCurrency(DateRange range) => _db
      .customSelect(
        'SELECT currency_code, '
        "COALESCE(SUM(CASE WHEN kind = 'income' THEN amount_minor END), 0) AS income, "
        "COALESCE(SUM(CASE WHEN kind = 'expense' THEN amount_minor END), 0) AS expense "
        'FROM transactions '
        "WHERE deleted_at IS NULL AND kind IN ('income', 'expense') "
        'AND occurred_on BETWEEN ?1 AND ?2 '
        'GROUP BY currency_code ORDER BY currency_code',
        variables: _vars(range),
        readsFrom: {_db.transactions},
      )
      .watch()
      .map(
        (rows) => [
          for (final r in rows)
            (
              currencyCode: r.read<String>('currency_code'),
              incomeMinor: r.read<int>('income'),
              expenseMinor: r.read<int>('expense'),
            ),
        ],
      );
}
