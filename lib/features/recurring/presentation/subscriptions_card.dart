import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../upcoming_providers.dart';

/// Annual cost of every active expense rule, with the total in base
/// currency and how many rules lack an exchange rate.
class SubscriptionsCard extends ConsumerWidget {
  const SubscriptionsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.finanColors;
    final text = Theme.of(context).textTheme;
    final summary = ref.watch(upcomingAnnualCostProvider);
    final base = ref.watch(upcomingBaseCurrencyProvider);
    if (summary == null || base == null || summary.items.isEmpty) return const SizedBox.shrink();

    final items = [...summary.items]
      ..sort((a, b) => (b.annualBaseMinor ?? 0).compareTo(a.annualBaseMinor ?? 0));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(l10n.upcomingSubscriptionsTitle),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final item in items) ...[
                ListTile(
                  title: Text(item.rule.name, overflow: TextOverflow.ellipsis),
                  subtitle: Text(l10n.upcomingSubscriptionsPerYear),
                  trailing: AmountText(
                    -item.annualMinor,
                    item.rule.currencyCode,
                    tone: AmountTone.expense,
                  ),
                ),
                const Divider(),
              ],
              ListTile(
                title: Text(l10n.upcomingSubscriptionsTotal, style: text.titleSmall),
                subtitle: summary.withoutRateCount > 0
                    ? Row(
                        children: [
                          Icon(Icons.warning_amber_rounded, size: 16, color: colors.warning),
                          const SizedBox(width: Insets.xs),
                          Text(l10n.upcomingWithoutRate(summary.withoutRateCount)),
                        ],
                      )
                    : null,
                trailing: AmountText(-summary.totalBaseMinor, base, tone: AmountTone.expense),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
