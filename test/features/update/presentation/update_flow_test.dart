import 'package:finan_app/app/app.dart';
import 'package:finan_app/app/router.dart';
import 'package:finan_app/core/app_version.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/features/update/domain/update_repository.dart';
import 'package:finan_app/features/update/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../loans/presentation/loan_ui_harness.dart';
import '../fake_update_repository.dart';

class _MovingClock extends Clock {
  DateTime current = DateTime(2026, 12, 20, 9);

  @override
  DateTime now() => current;
}

void main() {
  late FakeUpdateRepository repo;
  late MemorySnoozeStore snooze;
  late _MovingClock clock;

  setUp(() {
    repo = FakeUpdateRepository()..found = Ok(newVersion);
    snooze = MemorySnoozeStore();
    clock = _MovingClock();
  });

  Future<LoanUiHarness> open(WidgetTester tester, {bool auto = true}) async {
    final h = LoanUiHarness(tester);
    await h.start();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(h.f.db),
          clockProvider.overrideWithValue(clock),
          updateRepositoryProvider.overrideWithValue(repo),
          updateSnoozeStoreProvider.overrideWithValue(snooze),
          autoUpdateCheckProvider.overrideWithValue(auto),
        ],
        child: const FinanApp(),
      ),
    );
    await tester.pumpAndSettle();
    return h;
  }

  final title = find.text('Hay una versión nueva: 9.0.0');

  Future<void> resume(WidgetTester tester) async {
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pumpAndSettle();
  }

  testWidgets('offers the new version on opening; "Ahora no" lasts until the next day', (
    tester,
  ) async {
    final h = await open(tester);
    expect(title, findsOneWidget);
    expect(find.text('- Algo nuevo'), findsOneWidget);
    await tester.tap(find.text('Ahora no'));
    await tester.pumpAndSettle();
    expect(title, findsNothing);
    expect(snooze.day, '2026-12-20');

    await resume(tester);
    expect(title, findsNothing);

    clock.current = DateTime(2026, 12, 21, 9);
    await resume(tester);
    expect(title, findsOneWidget);
    await h.dispose();
  });

  testWidgets('a redirect under the notice does not take it away', (tester) async {
    final h = await open(tester);
    ProviderScope.containerOf(tester.element(find.byType(FinanApp)))
        .read(routerProvider)
        .go(Routes.more);
    await tester.pumpAndSettle();
    expect(title, findsOneWidget);
    await tester.tap(find.text('Ahora no'));
    await tester.pumpAndSettle();
    expect(title, findsNothing);
    await h.dispose();
  });

  testWidgets('says nothing when snoozed today, up to date, failed or in a debug build', (
    tester,
  ) async {
    snooze.day = '2026-12-20';
    final h = await open(tester);
    expect(repo.checks, 0);
    expect(title, findsNothing);

    clock.current = DateTime(2026, 12, 21);
    repo.found = const Err(NetworkFailure());
    await resume(tester);
    expect(repo.checks, 1);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(SnackBar), findsNothing);

    // A failed check is tried again the same day, a good one is not.
    repo.found = const Ok(null);
    await resume(tester);
    await resume(tester);
    expect(repo.checks, 2);
    await h.dispose();
  });

  testWidgets('does not check by itself when turned off', (tester) async {
    final h = await open(tester, auto: false);
    expect(repo.checks, 0);
    await h.dispose();
  });

  Future<void> search(WidgetTester tester) async {
    final tile = find.text('Buscar actualización');
    await tester.ensureVisible(tile);
    await tester.tap(tile);
    await tester.pumpAndSettle();
  }

  testWidgets('Más searches on demand and always answers', (tester) async {
    snooze.day = '2026-12-20';
    final h = await open(tester, auto: false);
    await tester.tap(find.text('Más'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Configuración'));
    await tester.pumpAndSettle();
    expect(find.text('Versión $appVersion'), findsOneWidget);

    repo.found = const Ok(null);
    await search(tester);
    expect(find.text('Ya tienes la última versión'), findsOneWidget);

    repo.found = const Err(NetworkFailure());
    await search(tester);
    expect(find.textContaining('Sin conexión'), findsOneWidget);

    repo.found = Ok(newVersion);
    await search(tester);
    expect(title, findsOneWidget);
    await h.dispose();
  });

  testWidgets('downloads with progress, can be cancelled and retried', (tester) async {
    final h = await open(tester);
    await tester.tap(find.text('Actualizar'));
    await tester.pump();
    await tester.pump();
    repo.onProgress!(42);
    await tester.pump();
    expect(find.text('Descargando… 42 %'), findsOneWidget);
    repo.onProgress!(100);
    await tester.pump();
    expect(find.text('Abriendo el instalador…'), findsOneWidget);

    repo.download.complete(const Err(UpdateFailure()));
    await tester.pumpAndSettle();
    expect(find.textContaining('No se pudo actualizar'), findsOneWidget);

    await tester.tap(find.text('Reintentar'));
    await tester.pump();
    await tester.pump();
    expect(repo.installs, 2);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('Actualizar'), findsOneWidget);

    await tester.tap(find.text('Actualizar'));
    await tester.pump();
    await tester.pump();
    repo.download.complete(const Ok(InstallOutcome.started));
    await tester.pumpAndSettle();
    expect(title, findsNothing);
    await h.dispose();
  });

  testWidgets('explains the permission before downloading', (tester) async {
    repo.allowed = false;
    final h = await open(tester);
    await tester.tap(find.text('Actualizar'));
    await tester.pumpAndSettle();
    expect(repo.installs, 0);
    expect(find.textContaining('Android necesita tu permiso'), findsOneWidget);
    await tester.tap(find.text('Abrir ajustes'));
    await tester.pumpAndSettle();
    expect(repo.settingsOpened, 1);

    repo.allowed = true;
    await tester.tap(find.text('Actualizar'));
    await tester.pump();
    await tester.pump();
    expect(repo.installs, 1);
    repo.download.complete(const Ok(InstallOutcome.started));
    await tester.pumpAndSettle();
    await h.dispose();
  });
}
