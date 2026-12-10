import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/db/database_provider.dart';
import '../data/upcoming_chart_store.dart';
import '../domain/upcoming_chart.dart';

part 'upcoming_chart_preference.g.dart';

@Riverpod(keepAlive: true)
UpcomingChartStore upcomingChartStore(Ref ref) =>
    UpcomingChartStore(ref.watch(appDatabaseProvider));

/// Chart chosen in "Próximos", persisted in `app_meta` (`upcoming.chart`).
@riverpod
class UpcomingChartPreference extends _$UpcomingChartPreference {
  @override
  Future<UpcomingChart> build() async =>
      await ref.watch(upcomingChartStoreProvider).read() ?? UpcomingChart.projection;

  Future<void> select(UpcomingChart chart) async {
    state = AsyncData(chart);
    await ref.read(upcomingChartStoreProvider).write(chart);
  }
}
