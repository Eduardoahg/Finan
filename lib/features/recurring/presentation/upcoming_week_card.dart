import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../l10n/l10n.dart';
import '../upcoming_providers.dart';

/// Inicio card "Próximos 7 días": outflows, items to confirm and an amber
/// alert (icon and text) when an account would go negative.
class UpcomingWeekCard extends ConsumerWidget {
  const UpcomingWeekCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(upcomingWeekProvider);
    if (summary == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final colors = context.finanColors;
    final text = Theme.of(context).textTheme;
    final negativeOn = summary.negativeOn;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: Insets.lg),
        Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => context.push(Routes.upcoming),
            child: Padding(
              padding: const EdgeInsets.all(Insets.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(l10n.upcomingWeekTitle, style: text.titleSmall)),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                  const SizedBox(height: Insets.md),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l10n.upcomingWeekOutflows, style: text.labelSmall),
                            const SizedBox(height: Insets.xs),
                            AmountText(
                              -summary.outflowBaseMinor,
                              summary.baseCurrency,
                              tone: AmountTone.expense,
                              textAlign: TextAlign.start,
                            ),
                          ],
                        ),
                      ),
                      if (summary.pendingCount > 0)
                        Chip(
                          avatar: Icon(Icons.pending_actions_outlined, color: colors.warning),
                          label: Text(l10n.upcomingWeekPending(summary.pendingCount)),
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                  if (negativeOn != null) ...[
                    const SizedBox(height: Insets.md),
                    Row(
                      children: [
                        Icon(Icons.warning_amber_rounded, size: 18, color: colors.warning),
                        const SizedBox(width: Insets.sm),
                        Expanded(
                          child: Text(
                            l10n.upcomingWeekNegative(
                              summary.negativeAccountName ?? '',
                              LocalDates.short(LocalDates.parse(negativeOn)),
                            ),
                            style: text.bodySmall?.copyWith(color: colors.warning),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
