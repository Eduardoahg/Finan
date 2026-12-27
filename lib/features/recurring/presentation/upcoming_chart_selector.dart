import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/entrance.dart';
import '../../../l10n/l10n.dart';
import '../domain/upcoming_chart.dart';
import 'outflow_heatmap.dart';
import 'projection_line_chart.dart';
import 'upcoming_category_bars.dart';
import 'upcoming_chart_preference.dart';

/// Card with the chart picker and the chosen chart. The choice persists in
/// `app_meta`.
class UpcomingChartSelector extends ConsumerWidget {
  const UpcomingChartSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final chart = ref.watch(upcomingChartPreferenceProvider).value;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Insets.lg),
        child: chart == null
            ? const SizedBox(height: 240, child: Center(child: CircularProgressIndicator()))
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SegmentedButton<UpcomingChart>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                        value: UpcomingChart.projection,
                        label: Text(l10n.upcomingChartProjection),
                      ),
                      ButtonSegment(
                        value: UpcomingChart.calendar,
                        label: Text(l10n.upcomingChartCalendar),
                      ),
                      ButtonSegment(
                        value: UpcomingChart.byCategory,
                        label: Text(l10n.upcomingChartByCategory),
                      ),
                    ],
                    selected: {chart},
                    onSelectionChanged: (s) =>
                        ref.read(upcomingChartPreferenceProvider.notifier).select(s.single),
                  ),
                  const SizedBox(height: Insets.lg),
                  Entrance(
                    key: ValueKey(chart),
                    rise: 0,
                    child: switch (chart) {
                      UpcomingChart.projection => const ProjectionLineChart(),
                      UpcomingChart.calendar => const OutflowHeatmap(),
                      UpcomingChart.byCategory => const UpcomingCategoryBars(),
                    },
                  ),
                ],
              ),
      ),
    );
  }
}
