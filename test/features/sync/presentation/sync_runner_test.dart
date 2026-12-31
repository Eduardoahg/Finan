import 'dart:async';

import 'package:finan_app/core/sync/pending_row.dart';
import 'package:finan_app/core/sync/sync_report.dart';
import 'package:finan_app/features/auth/providers.dart';
import 'package:finan_app/features/sync/presentation/sync_runner.dart';
import 'package:finan_app/features/sync/presentation/sync_scheduler.dart';
import 'package:finan_app/features/sync/providers.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late int cycles;

  Future<void> pumpRunner(WidgetTester tester) async {
    cycles = 0;
    final scheduler = SyncScheduler(
      sync: () async {
        cycles++;
        return const SyncReport(pushed: 0, pulled: 0, rejected: 0, completed: true);
      },
      pendingRows: () async => <PendingRow>{},
      localChanges: const Stream<void>.empty(),
    )..start();
    addTearDown(scheduler.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          cloudEnabledProvider.overrideWithValue(true),
          syncSchedulerProvider.overrideWithValue(scheduler),
          currentAccountSetupProvider.overrideWithValue(null),
          accountGoneCleanupProvider.overrideWithValue(null),
        ],
        child: const SyncRunner(child: SizedBox()),
      ),
    );
    await tester.pump();
  }

  testWidgets('the window getting the focus back looks for changes at once', (tester) async {
    await pumpRunner(tester);
    expect(cycles, 1);

    // Another window on top: this one is still visible, so it never hides.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(cycles, 1);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(cycles, 2);
  });
}
