import '../../backup/domain/csv_safety.dart';

/// One categorised expense, as much of it as a suggestion needs.
typedef PastExpense = ({String description, String? counterparty, String categoryId});

/// Picks the category a shop usually goes to, from the person's own history.
abstract final class CategorySuggester {
  /// [newestFirst] holds expenses with a live category. With one or two
  /// expenses of [merchant] the newest category wins, so a correction counts
  /// at once. With more, it is the one that appears at least twice in the
  /// three newest, or null.
  static String? pick(String merchant, Iterable<PastExpense> newestFirst) {
    final shop = _normalize(merchant);
    if (shop.isEmpty) return null;
    // Three matches settle it: older ones cannot change the answer.
    final ids = newestFirst
        .where((e) => _normalize(e.description) == shop || _normalize(e.counterparty ?? '') == shop)
        .take(3)
        .map((e) => e.categoryId)
        .toList();
    if (ids.isEmpty) return null;
    if (ids.length < 3) return ids.first;
    for (final id in ids) {
      if (ids.where((other) => other == id).length >= 2) return id;
    }
    return null;
  }

  /// Both sides are cleaned the way a stored description was.
  static String _normalize(String value) =>
      sanitizeImportedText(value).toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
}
