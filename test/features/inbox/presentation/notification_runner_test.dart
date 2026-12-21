import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/inbox/domain/inbox_repository.dart';
import 'package:finan_app/features/inbox/domain/notification_ingestor.dart';
import 'package:finan_app/features/inbox/presentation/notification_runner.dart';
import 'package:finan_app/features/inbox/providers.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Ready extends Notifier<bool> {
  @override
  bool build() => false;
  // ignore: use_setters_to_change_properties, test helper
  void set(bool v) => state = v;
}

final _readyProvider = NotifierProvider<_Ready, bool>(_Ready.new);

class _CountingIngestor implements NotificationIngestor {
  int runs = 0;
  @override
  Future<int> run() async => ++runs;
}

class _CountingRepo implements InboxRepository {
  int purges = 0;
  @override
  Future<Result<int>> purgeDecided() async {
    purges++;
    return const Ok(0);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('drains only once the database is ready', (tester) async {
    final ingestor = _CountingIngestor();
    final container = ProviderContainer(
      overrides: [
        notificationDrainReadyProvider.overrideWith((ref) => ref.watch(_readyProvider)),
        notificationIngestorProvider.overrideWithValue(ingestor),
        inboxRepositoryProvider.overrideWithValue(_CountingRepo()),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const Directionality(
          textDirection: TextDirection.ltr,
          child: NotificationRunner(child: SizedBox()),
        ),
      ),
    );
    await tester.pump();
    expect(ingestor.runs, 0);

    container.read(_readyProvider.notifier).set(true);
    await tester.pump();
    await tester.pump();
    expect(ingestor.runs, 1);
  });

  testWidgets('drains on the first frame when already ready', (tester) async {
    final ingestor = _CountingIngestor();
    final container = ProviderContainer(
      overrides: [
        notificationDrainReadyProvider.overrideWithValue(true),
        notificationIngestorProvider.overrideWithValue(ingestor),
        inboxRepositoryProvider.overrideWithValue(_CountingRepo()),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const Directionality(
          textDirection: TextDirection.ltr,
          child: NotificationRunner(child: SizedBox()),
        ),
      ),
    );
    await tester.pump();
    expect(ingestor.runs, 1);
  });

  testWidgets('purges old undecided text after each drain', (tester) async {
    final repo = _CountingRepo();
    final container = ProviderContainer(
      overrides: [
        notificationDrainReadyProvider.overrideWithValue(true),
        notificationIngestorProvider.overrideWithValue(_CountingIngestor()),
        inboxRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const Directionality(
          textDirection: TextDirection.ltr,
          child: NotificationRunner(child: SizedBox()),
        ),
      ),
    );
    await tester.pump();
    expect(repo.purges, 1);
  });
}
