import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../l10n/l10n.dart';
import '../domain/goal.dart';
import '../domain/goal_pace.dart';

/// Status chip of a goal (icon + text, never color alone): "Atrasada",
/// "Fecha pasada", "Lograda" or "Archivada". Nothing for an on-track goal.
class GoalStatusChip extends StatelessWidget {
  const GoalStatusChip({super.key, required this.goal, required this.today});

  final Goal goal;

  /// Local `YYYY-MM-DD`.
  final String today;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.finanColors;
    final (String, IconData, Color)? spec = switch (goal.status) {
      GoalStatus.archived => (
        l10n.goalStatusArchived,
        Icons.inventory_2_outlined,
        colors.textSecondary,
      ),
      GoalStatus.achieved => (l10n.goalStatusAchieved, Icons.check_circle_outline, colors.income),
      GoalStatus.active when GoalPace.isPastDeadline(goal, today) => (
        l10n.goalStatusPastDeadline,
        Icons.event_busy_outlined,
        colors.warning,
      ),
      GoalStatus.active when GoalPace.isBehind(goal, today) => (
        l10n.goalStatusBehind,
        Icons.schedule,
        colors.warning,
      ),
      GoalStatus.active => null,
    };
    if (spec == null) return const SizedBox.shrink();
    final (label, icon, color) = spec;
    return Chip(
      avatar: Icon(icon, size: 14, color: color),
      label: Text(label),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: EdgeInsets.zero,
      side: BorderSide(color: color),
    );
  }
}
