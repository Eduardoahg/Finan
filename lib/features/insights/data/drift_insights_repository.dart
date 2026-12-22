import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../domain/insight.dart';
import '../domain/insights_repository.dart';

/// Expenses for the assistant. Static SQL with bound parameters; a
/// subcategory is folded into its parent like in the reports.
class DriftInsightsRepository implements InsightsRepository {
  DriftInsightsRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<ExpenseFact>> watchExpensesSince(String fromDate) => _db
      .customSelect(
        'SELECT t.occurred_on, t.base_amount_minor, '
        'COALESCE(c.parent_id, t.category_id) AS root_id, t.counterparty_id, t.description, '
        't.recurring_rule_id IS NOT NULL AS from_rule '
        'FROM transactions t LEFT JOIN categories c ON c.id = t.category_id '
        "WHERE t.deleted_at IS NULL AND t.kind = 'expense' AND t.occurred_on >= ?1 "
        'ORDER BY t.occurred_on',
        variables: [Variable.withString(fromDate)],
        readsFrom: {_db.transactions, _db.categories},
      )
      .watch()
      .map(
        (rows) => [
          for (final r in rows)
            ExpenseFact(
              occurredOn: r.read<String>('occurred_on'),
              baseMinor: r.read<int>('base_amount_minor'),
              categoryId: r.readNullable<String>('root_id'),
              counterpartyId: r.readNullable<String>('counterparty_id'),
              description: r.read<String>('description'),
              fromRule: r.read<int>('from_rule') == 1,
            ),
        ],
      );
}
