import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/l10n.dart';
import '../../categories/domain/category.dart';
import '../../categories/providers.dart';
import '../../reports/presentation/horizontal_bars.dart';
import '../upcoming_providers.dart';

/// Expected outflows of the next 30 or 90 days, by category.
class UpcomingCategoryBars extends ConsumerStatefulWidget {
  const UpcomingCategoryBars({super.key});

  @override
  ConsumerState<UpcomingCategoryBars> createState() => _UpcomingCategoryBarsState();
}

class _UpcomingCategoryBarsState extends ConsumerState<UpcomingCategoryBars> {
  int _days = 30;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.finanColors;
    final text = Theme.of(context).textTheme;
    final data = ref.watch(upcomingByCategoryProvider(_days));
    final base = ref.watch(upcomingBaseCurrencyProvider);
    final categories = ref.watch(categoriesByIdProvider);

    final Widget body;
    if (data == null || base == null) {
      body = const SizedBox(height: 120, child: Center(child: CircularProgressIndicator()));
    } else if (data.byCategory.isEmpty) {
      body = Text(l10n.upcomingCategoriesEmpty, style: text.bodySmall);
    } else {
      final entries = data.byCategory.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
      body = HorizontalBars(
        currencyCode: base,
        color: colors.expense,
        items: [
          for (final e in entries)
            (
              label: _label(l10n.recurringNoCategory, categories, e.key),
              valueMinor: e.value,
              caption: null,
            ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SegmentedButton<int>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(value: 30, label: Text(l10n.upcomingRange30)),
            ButtonSegment(value: 90, label: Text(l10n.upcomingRange90)),
          ],
          selected: {_days},
          onSelectionChanged: (s) => setState(() => _days = s.single),
        ),
        const SizedBox(height: Insets.sm),
        body,
        if (data != null && data.withoutRateCount > 0) ...[
          const SizedBox(height: Insets.sm),
          Row(
            children: [
              Icon(Icons.warning_amber_rounded, size: 18, color: colors.warning),
              const SizedBox(width: Insets.sm),
              Expanded(
                child: Text(
                  l10n.upcomingMissingRates(data.withoutRateCount),
                  style: text.bodySmall,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  static String _label(String none, Map<String, Category> byId, String? id) {
    final category = id == null ? null : byId[id];
    return category == null ? none : categoryPath(category, byId);
  }
}
