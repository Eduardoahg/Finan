import 'insight.dart';

/// Reads the expenses the assistant looks at.
abstract interface class InsightsRepository {
  /// Live expenses (no transfers or adjustments) dated [fromDate]
  /// (`YYYY-MM-DD`) or later.
  Stream<List<ExpenseFact>> watchExpensesSince(String fromDate);
}
