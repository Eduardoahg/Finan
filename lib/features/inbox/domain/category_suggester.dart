import '../../backup/domain/csv_safety.dart';

/// One categorised expense, as much of it as a suggestion needs.
typedef PastExpense = ({String description, String? counterparty, String categoryId});

/// Picks the category a shop usually goes to, from the person's own history.
abstract final class CategorySuggester {
  /// [newestFirst] holds expenses with a live category. The result is the
  /// category that appears at least twice in the three newest expenses of
  /// [merchant], or the only one used there; otherwise null.
  static String? pick(String merchant, Iterable<PastExpense> newestFirst) {
    final shop = _normalize(merchant);
    if (shop.isEmpty) return null;
    // Three matches settle it: older ones cannot change the answer.
    final ids = newestFirst
        .where((e) => _normalize(e.description) == shop || _normalize(e.counterparty ?? '') == shop)
        .take(3)
        .map((e) => e.categoryId)
        .toList();
    if (ids.toSet().length == 1) return ids.first;
    for (final id in ids) {
      if (ids.where((other) => other == id).length >= 2) return id;
    }
    return null;
  }

  /// Both sides are cleaned the way a stored description was.
  static String _normalize(String value) =>
      sanitizeImportedText(value).toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
}
