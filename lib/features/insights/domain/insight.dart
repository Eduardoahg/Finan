/// One expense as the assistant sees it: base-currency amount and the keys
/// it groups by. Transfers and adjustments never become an [ExpenseFact].
class ExpenseFact {
  const ExpenseFact({
    required this.occurredOn,
    required this.baseMinor,
    this.categoryId,
    this.counterpartyId,
    this.description = '',
    this.fromRule = false,
  });

  /// Local date `YYYY-MM-DD`.
  final String occurredOn;
  final int baseMinor;

  /// Top-level category (a subcategory is already folded into its parent).
  final String? categoryId;
  final String? counterpartyId;
  final String description;

  /// Posted by a recurring rule.
  final bool fromRule;
}

/// Something worth telling the person about their spending. Amounts are in
/// the base currency, in minor units.
sealed class Insight {
  const Insight();
}

/// One recent expense far above what the category usually costs.
final class LargeExpense extends Insight {
  const LargeExpense({
    required this.occurredOn,
    required this.baseMinor,
    required this.categoryId,
    required this.timesTypical,
  });

  final String occurredOn;
  final int baseMinor;
  final String? categoryId;

  /// How many times the category's median, rounded down (at least 3).
  final int timesTypical;
}

/// A category spent clearly more this month than its average up to the
/// same day of the month.
final class CategorySpike extends Insight {
  const CategorySpike({
    required this.categoryId,
    required this.currentMinor,
    required this.averageMinor,
    required this.increaseBp,
  });

  final String categoryId;
  final int currentMinor;
  final int averageMinor;

  /// Increase over the average in basis points (1 % = 100 bp).
  final int increaseBp;
}

/// The same charge, at about the same amount, once a month for several
/// months, and no recurring rule posts it.
final class PossibleSubscription extends Insight {
  const PossibleSubscription({
    required this.counterpartyId,
    required this.description,
    required this.typicalMinor,
    required this.months,
  });

  /// Grouped by this counterparty; null when grouped by [description].
  final String? counterpartyId;
  final String description;
  final int typicalMinor;
  final int months;
}

/// Many small expenses in one category this month that add up.
final class SmallFrequent extends Insight {
  const SmallFrequent({required this.categoryId, required this.count, required this.totalMinor});

  final String? categoryId;
  final int count;
  final int totalMinor;
}
