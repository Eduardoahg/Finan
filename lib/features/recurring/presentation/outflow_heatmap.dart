import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/currency.dart';
import '../../../core/money/money_formatter.dart';
import '../../../core/privacy/privacy_mode.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../l10n/l10n.dart';
import '../domain/outflow_heat_levels.dart';
import '../upcoming_providers.dart';

/// Heat calendar: 13 weeks (columns, Monday first) by 7 days (rows). The
/// intensity is the quartile of the day's outflows in base currency; each
/// cell announces its date and amount (hidden in privacy mode).
class OutflowHeatmap extends ConsumerWidget {
  const OutflowHeatmap({super.key});

  static const weeks = 13;
  static const _gap = Insets.xs;
  static const _maxCell = 28.0;
  static const _legendCell = 12.0;

  /// Theme opacity of the `expense` token per level 1..4.
  static const levelOpacity = [0.25, 0.45, 0.7, 1.0];

  static const _formatter = MoneyFormatter();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.finanColors;
    final text = Theme.of(context).textTheme;
    final hidden = ref.watch(privacyModeProvider);
    final today = LocalDates.parse(ref.watch(upcomingTodayProvider));
    final data = ref.watch(upcomingOutflowsProvider());
    final base = ref.watch(upcomingBaseCurrencyProvider);
    if (data == null || base == null) {
      return const SizedBox(height: 120, child: Center(child: CircularProgressIndicator()));
    }
    final currency = Currency.of(base);
    final values = data.byDay.values.toList();
    final start = DateTime(today.year, today.month, today.day - (today.weekday - 1));

    Color fill(int level) => level == 0
        ? colors.surfaceMuted
        : colors.expense.withValues(alpha: levelOpacity[level - 1]);

    Widget cell(DateTime date, double size) {
      if (date.isBefore(today)) return SizedBox.square(dimension: size);
      final key = LocalDates.format(date);
      final value = data.byDay[key] ?? 0;
      final amount = value == 0
          ? l10n.upcomingHeatNone
          : (hidden ? l10n.amountHidden : _formatter.formatMinor(value, currency));
      final message = l10n.upcomingHeatCell(LocalDates.short(date), amount);
      return Semantics(
        label: message,
        child: Tooltip(
          message: message,
          excludeFromSemantics: true,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: fill(OutflowHeatLevels.levelOf(value, values)),
              borderRadius: BorderRadius.circular(Radii.sm / 2),
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          label: l10n.upcomingHeatSemantics,
          container: true,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = ((constraints.maxWidth - _gap * (weeks - 1)) / weeks).clamp(
                0.0,
                _maxCell,
              );
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var w = 0; w < weeks; w++) ...[
                    if (w > 0) const SizedBox(width: _gap),
                    Column(
                      children: [
                        for (var d = 0; d < 7; d++) ...[
                          if (d > 0) const SizedBox(height: _gap),
                          cell(DateTime(start.year, start.month, start.day + w * 7 + d), size),
                        ],
                      ],
                    ),
                  ],
                ],
              );
            },
          ),
        ),
        const SizedBox(height: Insets.md),
        Row(
          children: [
            Text(l10n.upcomingHeatLess, style: text.labelSmall),
            const SizedBox(width: Insets.sm),
            for (var level = 0; level <= OutflowHeatLevels.levelCount; level++) ...[
              if (level > 0) const SizedBox(width: _gap),
              Container(
                width: _legendCell,
                height: _legendCell,
                decoration: BoxDecoration(
                  color: fill(level),
                  borderRadius: BorderRadius.circular(Radii.sm / 2),
                ),
              ),
            ],
            const SizedBox(width: Insets.sm),
            Text(l10n.upcomingHeatMore, style: text.labelSmall),
          ],
        ),
        if (data.withoutRateCount > 0) ...[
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
}
