import 'package:finan_app/core/sync/sync_report.dart';
import 'package:finan_app/core/theme/app_theme.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/features/sync/domain/sync_status.dart';
import 'package:finan_app/features/sync/presentation/sync_scheduler.dart';
import 'package:finan_app/features/sync/presentation/sync_status_tile.dart';
import 'package:finan_app/features/sync/providers.dart';
import 'package:finan_app/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _nowMs = 1765000000000;

class _FixedClock extends Clock {
  const _FixedClock();

  @override
  int deviceUtcMs() => _nowMs;
}

void main() {
  late int syncCalls;

  Future<void> mount(WidgetTester tester, SyncStatus status, {bool compact = false}) async {
    syncCalls = 0;
    final scheduler = SyncScheduler(
      sync: () async {
        syncCalls++;
        return const SyncReport(pushed: 0, pulled: 0, rejected: 0, completed: true);
      },
      pendingRows: () async => const {},
      localChanges: const Stream.empty(),
    );
    addTearDown(scheduler.dispose);
    // A fresh scope per mount: overrides of a live scope are not replaced.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          clockProvider.overrideWithValue(const _FixedClock()),
          syncStatusProvider.overrideWith((ref) => Stream.value(status)),
          syncSchedulerProvider.overrideWithValue(scheduler),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('es'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(body: SyncStatusTile(compact: compact)),
        ),
      ),
    );
    // Not pumpAndSettle: the running state shows an endless spinner.
    await tester.pump();
    await tester.pump();
  }

  DateTime ago(Duration d) => DateTime.fromMillisecondsSinceEpoch(_nowMs - d.inMilliseconds);

  testWidgets('synced: shows how long ago', (tester) async {
    await mount(tester, SyncStatus(lastSuccess: ago(const Duration(minutes: 7))));
    expect(find.text('Sincronizado hace 7 min'), findsOneWidget);
  });

  testWidgets('just synced and never synced', (tester) async {
    await mount(tester, SyncStatus(lastSuccess: ago(const Duration(seconds: 20))));
    expect(find.text('Sincronizado hace un momento'), findsOneWidget);
    await mount(tester, const SyncStatus());
    expect(find.text('Aún no se ha sincronizado'), findsOneWidget);
  });

  testWidgets('compact: one line that syncs when tapped', (tester) async {
    await mount(tester, SyncStatus(lastSuccess: ago(const Duration(seconds: 20))), compact: true);
    expect(find.text('Sincronizar ahora'), findsNothing);
    final before = syncCalls;
    await tester.tap(find.text('Sincronizado hace un momento'));
    await tester.pump();
    expect(syncCalls, before + 1);
    await mount(tester, const SyncStatus(rejected: 1), compact: true);
    expect(find.text('1 cambio no se pudo subir'), findsOneWidget);
  });

  testWidgets('pending changes', (tester) async {
    await mount(tester, SyncStatus(lastSuccess: ago(const Duration(hours: 2)), pending: 3));
    expect(find.text('3 cambios por subir'), findsOneWidget);
    await mount(tester, const SyncStatus(pending: 1));
    expect(find.text('1 cambio por subir'), findsOneWidget);
  });

  testWidgets('rejected changes', (tester) async {
    await mount(tester, const SyncStatus(rejected: 2, pending: 1));
    expect(find.text('2 cambios no se pudieron subir'), findsOneWidget);
    await mount(tester, const SyncStatus(rejected: 1));
    expect(find.text('1 cambio no se pudo subir'), findsOneWidget);
  });

  testWidgets('"Sincronizar ahora" runs a cycle; disabled while one runs', (tester) async {
    await mount(tester, const SyncStatus());
    await tester.tap(find.text('Sincronizar ahora'));
    await tester.pumpAndSettle();
    expect(syncCalls, 1);

    await mount(tester, const SyncStatus(running: true));
    final button = find.ancestor(
      of: find.text('Sincronizar ahora'),
      matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
    );
    expect(tester.widget<ButtonStyleButton>(button).onPressed, isNull);
  });
}
