import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../domain/goal.dart';
import '../providers.dart';
import 'goal_detail_page.dart';
import 'goal_tile.dart';

/// "Más → Metas": sections Activas, Logradas and Archivadas. From 1024 dp
/// the selected goal opens in a pane next to the list; below it navigates
/// to the detail.
class GoalsPage extends ConsumerStatefulWidget {
  const GoalsPage({super.key});

  @override
  ConsumerState<GoalsPage> createState() => _GoalsPageState();
}

class _GoalsPageState extends ConsumerState<GoalsPage> {
  String? _selectedId;

  void _open(Goal goal, {required bool wide}) {
    if (wide) {
      setState(() => _selectedId = goal.id);
    } else {
      context.push(Routes.goal(goal.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final wide = MediaQuery.sizeOf(context).width >= Breakpoints.expanded;
    final today = LocalDates.format(ref.watch(clockProvider).now());
    void add() => context.push(Routes.newGoal);

    final list = ref
        .watch(goalsProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(child: Text(l10n.goalsLoadError)),
          data: (all) {
            if (all.isEmpty) {
              return EmptyState(
                icon: Icons.flag_outlined,
                title: l10n.goalsEmptyTitle,
                message: l10n.goalsEmptyMessage,
                actionLabel: l10n.goalsAdd,
                onAction: add,
              );
            }
            Widget section(String label, GoalStatus status) {
              final goals = [
                for (final g in all)
                  if (g.status == status) g,
              ];
              if (goals.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionLabel(label),
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        for (var i = 0; i < goals.length; i++) ...[
                          if (i > 0) const Divider(height: 1, indent: 72),
                          GoalTile(
                            goal: goals[i],
                            today: today,
                            selected: wide && goals[i].id == _selectedId,
                            onTap: () => _open(goals[i], wide: wide),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              );
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(Insets.lg, 0, Insets.lg, 96),
              children: [
                section(l10n.goalsSectionActive, GoalStatus.active),
                section(l10n.goalsSectionAchieved, GoalStatus.achieved),
                section(l10n.goalsSectionArchived, GoalStatus.archived),
              ],
            );
          },
        );

    final selected = _selectedId;
    return Scaffold(
      // With the sidebar in view, it is the way out.
      appBar: AppBar(automaticallyImplyLeading: !wide, title: Text(l10n.goalsTitle)),
      floatingActionButton: FloatingActionButton.extended(
        // Other shell branches also keep a FAB alive; avoid Hero tag clashes.
        heroTag: 'goals-add',
        onPressed: add,
        icon: const Icon(Icons.add),
        label: Text(l10n.goalsAdd),
      ),
      body: wide
          ? Row(
              children: [
                SizedBox(width: 420, child: list),
                const VerticalDivider(width: 1),
                Expanded(
                  child: selected == null
                      ? Center(child: Text(l10n.goalsSelectOne))
                      : GoalDetailPage(
                          key: ValueKey(selected),
                          goalId: selected,
                          embedded: true,
                          onClosed: () => setState(() => _selectedId = null),
                        ),
                ),
              ],
            )
          : list,
    );
  }
}
