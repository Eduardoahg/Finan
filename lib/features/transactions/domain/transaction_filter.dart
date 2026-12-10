import 'package:freezed_annotation/freezed_annotation.dart';

import 'transaction_entry.dart';

part 'transaction_filter.freezed.dart';

/// Criteria for listing transactions. Empty sets mean "any".
///
/// Amount bounds compare the amount in base currency (absolute value), so
/// one filter works across currencies.
@freezed
abstract class TransactionFilter with _$TransactionFilter {
  const factory TransactionFilter({
    DateTime? from,
    DateTime? to,
    @Default(<TransactionKind>{}) Set<TransactionKind> kinds,
    @Default(<String>{}) Set<String> accountIds,

    /// Selecting a parent category also matches its subcategories.
    @Default(<String>{}) Set<String> categoryIds,
    @Default(<String>{}) Set<String> incomeSourceIds,
    @Default(<String>{}) Set<String> tags,
    String? counterparty,
    int? minBaseMinor,
    int? maxBaseMinor,
    @Default('') String text,
  }) = _TransactionFilter;

  const TransactionFilter._();

  /// Number of active criteria (for the "Filtros (n)" badge).
  int get activeCount => [
    from != null || to != null,
    kinds.isNotEmpty,
    accountIds.isNotEmpty,
    categoryIds.isNotEmpty,
    incomeSourceIds.isNotEmpty,
    tags.isNotEmpty,
    (counterparty ?? '').trim().isNotEmpty,
    minBaseMinor != null || maxBaseMinor != null,
  ].where((active) => active).length;

  /// Applies the criteria that are evaluated in memory (text and tags).
  bool matchesInMemory(TransactionEntry e, {required String searchableText}) {
    if (tags.isNotEmpty) {
      final lower = {for (final t in e.tags) t.toLowerCase()};
      if (!tags.any((t) => lower.contains(t.toLowerCase()))) return false;
    }
    final q = text.trim().toLowerCase();
    if (q.isNotEmpty && !searchableText.toLowerCase().contains(q)) return false;
    return true;
  }
}
