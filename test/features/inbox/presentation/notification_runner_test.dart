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

void main() {
  testWidgets('drains only once the database is ready', (tester) async {
    final ingestor = _CountingIngestor();
    final container = ProviderContainer(
      overrides: [
        notificationDrainReadyProvider.overrideWith((ref) => ref.watch(_readyProvider)),
        notificationIngestorProvider.overrideWithValue(ingestor),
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
}
