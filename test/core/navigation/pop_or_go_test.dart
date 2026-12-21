import 'package:finan_app/core/navigation/pop_or_go.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late GoRouter router;

  Widget page(String title, {String? pushTo, String? leaveTo}) => Scaffold(
    body: Column(
      children: [
        Text(title),
        if (pushTo != null)
          Builder(
            builder: (context) =>
                TextButton(onPressed: () => context.push(pushTo), child: Text('push $pushTo')),
          ),
        if (leaveTo != null)
          Builder(
            builder: (context) =>
                TextButton(onPressed: () => context.popOrGo(leaveTo), child: const Text('leave')),
          ),
      ],
    ),
  );

  Future<void> pump(WidgetTester tester, String initial) async {
    router = GoRouter(
      initialLocation: initial,
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => Column(
            children: [
              Expanded(child: shell),
              TextButton(onPressed: () => shell.goBranch(0), child: const Text('tab tx')),
              TextButton(onPressed: () => shell.goBranch(1), child: const Text('tab more')),
              Text('index ${shell.currentIndex}'),
            ],
          ),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(path: '/tx', builder: (_, _) => page('Movements', pushTo: '/more/inbox')),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/more',
                  builder: (_, _) => page('More'),
                  routes: [
                    GoRoute(
                      path: 'inbox',
                      builder: (_, _) => page('Inbox', pushTo: '/more/inbox/paste'),
                      routes: [
                        GoRoute(
                          path: 'paste',
                          builder: (_, _) => page('Paste', leaveTo: '/more/inbox'),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
  }

  testWidgets('a flow opened from another tab returns to it and stays in that tab', (tester) async {
    await pump(tester, '/tx');
    await tester.tap(find.text('push /more/inbox'));
    await tester.pumpAndSettle();
    expect(find.text('Inbox'), findsOneWidget);
    await tester.tap(find.text('push /more/inbox/paste'));
    await tester.pumpAndSettle();
    expect(find.text('Paste'), findsOneWidget);
    expect(find.text('index 0'), findsOneWidget);

    await tester.tap(find.text('leave'));
    await tester.pumpAndSettle();
    expect(find.text('Inbox'), findsOneWidget);
    expect(find.text('index 0'), findsOneWidget);
  });

  testWidgets('with nothing to pop (deep link) it goes to the fallback', (tester) async {
    await pump(tester, '/more/inbox/paste');
    expect(find.text('Paste'), findsOneWidget);
    await tester.tap(find.text('leave'));
    await tester.pumpAndSettle();
    expect(find.text('Inbox'), findsOneWidget);
  });
}
