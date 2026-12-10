import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../domain/recurring_rule.dart';
import '../providers.dart';

/// History of occurrences that expired in "Por confirmar" and were skipped.
class AutoSkippedPage extends ConsumerWidget {
  const AutoSkippedPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final skipped = ref.watch(autoSkippedProvider);
    final rules = {
      for (final r in ref.watch(recurringRulesProvider).value ?? const <RecurringRule>[]) r.id: r,
    };
    return Scaffold(
      appBar: AppBar(title: Text(l10n.upcomingAutoSkippedLink)),
      body: skipped.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(l10n.upcomingLoadError)),
        data: (list) => list.isEmpty
            ? EmptyState(
                icon: Icons.history,
                title: l10n.upcomingAutoSkippedLink,
                message: l10n.upcomingAutoSkippedEmpty,
              )
            : ListView(
                padding: const EdgeInsets.all(Insets.lg),
                children: [
                  ConstrainedContent(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.upcomingAutoSkippedMessage,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: Insets.lg),
                        Card(
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: [
                              for (var i = 0; i < list.length; i++) ...[
                                if (i > 0) const Divider(),
                                ListTile(
                                  leading: const Icon(Icons.history),
                                  title: Text(rules[list[i].ruleId]?.name ?? '—'),
                                  subtitle: Text(LocalDates.short(LocalDates.parse(list[i].dueOn))),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
