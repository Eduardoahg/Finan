import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/db/database_provider.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/dates.dart';
import 'data/drift_insights_repository.dart';
import 'domain/insight.dart';
import 'domain/insights_engine.dart';
import 'domain/insights_repository.dart';

part 'providers.g.dart';

@Riverpod(keepAlive: true)
InsightsRepository insightsRepository(Ref ref) =>
    DriftInsightsRepository(ref.watch(appDatabaseProvider));

/// What the assistant has to say today, recomputed when expenses change.
@riverpod
Stream<List<Insight>> insights(Ref ref) {
  final now = ref.watch(clockProvider).now();
  final today = DateTime(now.year, now.month, now.day);
  return ref
      .watch(insightsRepositoryProvider)
      .watchExpensesSince(LocalDates.format(InsightsEngine.windowStart(today)))
      .map((facts) => InsightsEngine.compute(facts, today: today));
}
