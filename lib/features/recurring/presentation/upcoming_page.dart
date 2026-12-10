import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../providers.dart';
import 'pending_section.dart';
import 'subscriptions_card.dart';
import 'upcoming_chart_selector.dart';
import 'upcoming_list.dart';

/// "Próximos": items to confirm, a selectable chart, the next 90 days and
/// the subscriptions' annual cost. From 1024 dp the chart sits on the left
/// and the lists on the right.
class UpcomingPage extends ConsumerWidget {
  const UpcomingPage({super.key});

  static const _padding = EdgeInsets.fromLTRB(Insets.lg, 0, Insets.lg, Insets.xxl);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final rules = ref.watch(recurringRulesProvider);
    final pending = ref.watch(pendingOccurrencesProvider);
    final hasSkipped = ref.watch(autoSkippedProvider).value?.isNotEmpty ?? false;
    final wide = MediaQuery.sizeOf(context).width >= Breakpoints.expanded;

    final charts = <Widget>[const UpcomingChartSelector(), const SubscriptionsCard()];
    final lists = <Widget>[
      const PendingSection(),
      const UpcomingList(),
      if (hasSkipped) ...[
        const SizedBox(height: Insets.lg),
        Card(
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            leading: const Icon(Icons.history),
            title: Text(l10n.upcomingAutoSkippedLink),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(Routes.autoSkipped),
          ),
        ),
      ],
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.upcomingTitle),
        actions: [
          IconButton(
            tooltip: l10n.recurringTitle,
            icon: const Icon(Icons.event_repeat_outlined),
            onPressed: () => context.push(Routes.recurring),
          ),
        ],
      ),
      body: rules.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(l10n.upcomingLoadError)),
        data: (list) {
          if (list.isEmpty && (pending.value?.isEmpty ?? true)) {
            return EmptyState(
              icon: Icons.event_repeat_outlined,
              title: l10n.recurringEmptyTitle,
              message: l10n.recurringEmptyMessage,
              actionLabel: l10n.recurringEmptyAction,
              onAction: () => context.push(Routes.newRecurring),
            );
          }
          if (!wide) {
            return ListView(
              padding: _padding,
              children: [
                ConstrainedContent(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [lists.first, ...charts, ...lists.skip(1)],
                  ),
                ),
              ],
            );
          }
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: Insets.lg),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _Pane(children: charts)),
                const SizedBox(width: Insets.xl),
                Expanded(child: _Pane(children: lists)),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Pane extends StatelessWidget {
  const _Pane({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.only(bottom: Insets.xxl),
    children: [Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children)],
  );
}
