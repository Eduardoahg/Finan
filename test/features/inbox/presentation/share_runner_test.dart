import 'package:finan_app/app/router.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/features/app_lock/providers.dart';
import 'package:finan_app/features/inbox/domain/share_inbox.dart';
import 'package:finan_app/features/inbox/presentation/paste_alert_args.dart';
import 'package:finan_app/features/inbox/presentation/paste_alert_incoming.dart';
import 'package:finan_app/features/inbox/presentation/share_runner.dart';
import 'package:finan_app/features/inbox/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_share_inbox.dart';

class _Owner extends Notifier<String?> {
  @override
  String? build() => 'u1';
  // ignore: use_setters_to_change_properties, test helper
  void set(String? v) => state = v;
}

class _Flag extends Notifier<bool> {
  _Flag(this.initial);
  final bool initial;
  @override
  bool build() => initial;
  // ignore: use_setters_to_change_properties, test helper
  void set(bool v) => state = v;
}

final _lockedProvider = NotifierProvider<_Flag, bool>(() => _Flag(false));
final _ownerProvider = NotifierProvider<_Owner, String?>(_Owner.new);
final _readyProvider = NotifierProvider<_Flag, bool>(() => _Flag(true));

/// Stands in for PasteAlertPage: records the args it opens with and every
/// share handed to the open page.
class _Probe extends ConsumerStatefulWidget {
  const _Probe({required this.args, required this.log});
  final Object? args;
  final List<Object?> log;

  @override
  ConsumerState<_Probe> createState() => _ProbeState();
}

class _ProbeState extends ConsumerState<_Probe> {
  late final int stateId = ++_states;
  static int _states = 0;

  @override
  void initState() {
    super.initState();
    widget.log.add(('init', stateId, widget.args));
    ref.listenManual(pasteAlertIncomingProvider, (_, incoming) {
      widget.log.add(('update', stateId, incoming));
    });
  }

  @override
  Widget build(BuildContext context) => const Text('paste');
}

/// A share is taken asynchronously, then the route animates in.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  late List<Object?> log;
  late FakeShareInbox share;
  late ProviderContainer container;
  late GoRouter router;

  Future<void> pump(
    WidgetTester tester, {
    bool locked = false,
    bool ready = true,
    SharedPayload? pending,
  }) async {
    log = [];
    share = FakeShareInbox(pending: pending);
    router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Text('home')),
        GoRoute(
          path: Routes.pasteAlert,
          builder: (_, state) => _Probe(args: state.extra, log: log),
        ),
      ],
    );
    container = ProviderContainer(
      overrides: [
        shareInboxProvider.overrideWithValue(share),
        routerProvider.overrideWithValue(router),
        sessionUserIdProvider.overrideWith((ref) => ref.watch(_ownerProvider)),
        isAppLockedProvider.overrideWith((ref) => ref.watch(_lockedProvider)),
        notificationDrainReadyProvider.overrideWith((ref) => ref.watch(_readyProvider)),
        _lockedProvider.overrideWith(() => _Flag(locked)),
        _readyProvider.overrideWith(() => _Flag(ready)),
      ],
    );
    addTearDown(container.dispose);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          builder: (context, child) => ShareRunner(child: child ?? const SizedBox()),
        ),
      ),
    );
    await settle(tester);
  }

  testWidgets('opens paste alert with the shared text', (tester) async {
    await pump(tester, pending: const SharedText('RD\$ 500'));
    expect(find.text('paste'), findsOneWidget);
    expect(log, hasLength(1));
    final (_, _, args) = log.single! as (String, int, Object?);
    expect(args, isA<PasteAlertTextArgs>());
    expect((args! as PasteAlertTextArgs).text, 'RD\$ 500');
  });

  testWidgets('opens paste alert with image args for a shared image', (tester) async {
    await pump(tester, pending: const SharedImage());
    final (_, _, args) = log.single! as (String, int, Object?);
    expect(args, isA<PasteAlertSharedImageArgs>());
  });

  testWidgets('does nothing when nothing is pending', (tester) async {
    await pump(tester);
    expect(find.text('home'), findsOneWidget);
    expect(log, isEmpty);
  });

  testWidgets('waits while locked and opens once unlocked', (tester) async {
    await pump(tester, locked: true, pending: const SharedText('x'));
    expect(find.text('home'), findsOneWidget);
    expect(share.takeCalls, 0, reason: 'must not consume the item while locked');
    expect(log, isEmpty);

    container.read(_lockedProvider.notifier).set(false);
    await settle(tester);
    expect(find.text('paste'), findsOneWidget);
    expect(log, hasLength(1));
  });

  testWidgets('waits until the account database is ready', (tester) async {
    await pump(tester, ready: false, pending: const SharedText('x'));
    expect(share.takeCalls, 0);
    expect(log, isEmpty);

    container.read(_readyProvider.notifier).set(true);
    await settle(tester);
    expect(log, hasLength(1));
  });

  testWidgets('a shared item is opened only once', (tester) async {
    await pump(tester, pending: const SharedText('x'));
    expect(log, hasLength(1));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settle(tester);
    expect(log, hasLength(1));
  });

  testWidgets('onShared while running opens the new item', (tester) async {
    await pump(tester);
    expect(log, isEmpty);
    share.emitShared(const SharedText('nuevo'));
    await settle(tester);
    expect(log, hasLength(1));
    expect(find.text('paste'), findsOneWidget);
  });

  testWidgets('a second share on the paste page goes to the same page', (tester) async {
    await pump(tester, pending: const SharedText('uno'));
    share.emitShared(const SharedText('dos'));
    await settle(tester);
    // One page State: init once, then update with the new args.
    expect(log, hasLength(2));
    final (kind1, id1, _) = log[0]! as (String, int, Object?);
    final (kind2, id2, args2) = log[1]! as (String, int, Object?);
    expect(kind1, 'init');
    expect(kind2, 'update');
    expect(id2, id1);
    expect((args2! as PasteAlertTextArgs).text, 'dos');
    // Only one paste page stacked.
    router.pop();
    await settle(tester);
    expect(find.text('paste'), findsNothing);
  });

  testWidgets('two shared images in a row give distinct args', (tester) async {
    await pump(tester, pending: const SharedImage());
    share.emitShared(const SharedImage());
    await settle(tester);
    expect(log, hasLength(2));
    final a = (log[0]! as (String, int, Object?)).$3;
    final b = (log[1]! as (String, int, Object?)).$3;
    expect(identical(a, b), isFalse);
  });

  testWidgets('a held share is dropped when the account changes', (tester) async {
    await pump(tester, locked: true, pending: const SharedText('de u1'));
    // Taken while the lock closed behind it: held, not opened.
    container.read(_lockedProvider.notifier).set(false);
    container.read(_ownerProvider.notifier).set('u2');
    await settle(tester);
    expect(log, isEmpty);
  });

  testWidgets('a share handed to the open page is cleared when the account changes', (
    tester,
  ) async {
    await pump(tester, pending: const SharedText('uno'));
    container.read(pasteAlertIncomingProvider.notifier).deliver(const PasteAlertArgs.text('dos'));
    container.read(_ownerProvider.notifier).set('u2');
    await tester.pump();
    expect(container.read(pasteAlertIncomingProvider), isNull);
  });

  testWidgets('is inert when sharing is unsupported', (tester) async {
    log = [];
    share = FakeShareInbox(supported: false, pending: const SharedText('x'));
    router = GoRouter(
      routes: [GoRoute(path: '/', builder: (_, _) => const Text('home'))],
    );
    container = ProviderContainer(
      overrides: [
        shareInboxProvider.overrideWithValue(share),
        routerProvider.overrideWithValue(router),
        sessionUserIdProvider.overrideWithValue(null),
        isAppLockedProvider.overrideWithValue(false),
        notificationDrainReadyProvider.overrideWithValue(true),
      ],
    );
    addTearDown(container.dispose);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          builder: (context, child) => ShareRunner(child: child ?? const SizedBox()),
        ),
      ),
    );
    await tester.pump();
    expect(share.takeCalls, 0);
  });
}
