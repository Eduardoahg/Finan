import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/rounding.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../../categories/providers.dart';
import '../../counterparties/domain/counterparty.dart';
import '../../counterparties/providers.dart';
import '../../settings/providers.dart';
import '../domain/insight.dart';
import '../providers.dart';

/// Inicio card «El asistente notó»: up to three things worth knowing about
/// the person's spending, worked out on the device. Hidden when there is
/// nothing to say.
class InsightsCard extends ConsumerWidget {
  const InsightsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final insights = ref.watch(insightsProvider).value ?? const <Insight>[];
    final base = ref.watch(appSettingsProvider).value?.baseCurrency;
    if (insights.isEmpty || base == null) return const SizedBox.shrink();

    final l10n = context.l10n;
    final colors = context.finanColors;
    final categories = ref.watch(categoriesByIdProvider);
    final counterparties = <String, String>{
      for (final c in ref.watch(counterpartiesProvider(null)).value ?? const <Counterparty>[])
        c.id: c.name,
    };
    String category(String? id) =>
        (id == null ? null : categories[id]?.name) ?? l10n.insightNoCategory;
    String percent(int bp) => divRoundHalfEven(BigInt.from(bp), BigInt.from(100)).toString();

    Widget tile(Insight insight) {
      final (icon, color, title, subtitle, amount) = switch (insight) {
        LargeExpense(:final occurredOn, :final baseMinor, :final categoryId, :final timesTypical) =>
          (
            Icons.priority_high,
            colors.warning,
            l10n.insightLargeTitle(category(categoryId)),
            l10n.insightLargeSubtitle(LocalDates.short(LocalDates.parse(occurredOn)), timesTypical),
            baseMinor,
          ),
        CategorySpike(:final categoryId, :final currentMinor, :final increaseBp) => (
          Icons.trending_up,
          colors.warning,
          l10n.insightSpikeTitle(category(categoryId), percent(increaseBp)),
          l10n.insightSpikeSubtitle,
          currentMinor,
        ),
        PossibleSubscription(
          :final counterpartyId,
          :final description,
          :final typicalMinor,
          :final months,
        ) =>
          (
            Icons.repeat,
            colors.textSecondary,
            l10n.insightSubscriptionTitle(
              (counterpartyId == null ? null : counterparties[counterpartyId]) ??
                  (description.isEmpty ? l10n.insightNoCategory : description),
            ),
            l10n.insightSubscriptionSubtitle(months),
            typicalMinor,
          ),
        SmallFrequent(:final categoryId, :final count, :final totalMinor) => (
          Icons.scatter_plot_outlined,
          colors.textSecondary,
          l10n.insightSmallTitle(count, category(categoryId)),
          l10n.insightSmallSubtitle,
          totalMinor,
        ),
      };
      return ListTile(
        leading: Icon(icon, color: color),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: AmountText(amount, base),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(l10n.insightsTitle),
        Card(
          key: const ValueKey('insights-card'),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < insights.length; i++) ...[
                if (i > 0) const Divider(indent: 56),
                tile(insights[i]),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
