import 'package:finan_app/core/app_version.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/feedback/domain/bug_report.dart';
import 'package:finan_app/features/feedback/presentation/bug_report_page.dart';
import 'package:finan_app/features/feedback/providers.dart';
import 'package:finan_app/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class _FakeRepo implements BugReportRepository {
  _FakeRepo(this.result);

  final Result<void> result;
  final sent = <BugReportDraft>[];

  @override
  Future<Result<void>> submit(BugReportDraft draft) async {
    sent.add(draft);
    return result;
  }
}

void main() {
  Future<void> pumpPage(WidgetTester tester, _FakeRepo repo) async {
    final router = GoRouter(
      initialLocation: '/report',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const Scaffold(body: Text('home')),
          routes: [GoRoute(path: 'report', builder: (context, state) => const BugReportPage())],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [bugReportRepositoryProvider.overrideWithValue(repo)],
        child: MaterialApp.router(
          locale: const Locale('es'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('sends the chosen kind and text, then leaves with a thank-you', (tester) async {
    final repo = _FakeRepo(const Ok(null));
    await pumpPage(tester, repo);

    expect(find.textContaining(appVersion), findsOneWidget);
    await tester.tap(find.text('Idea'));
    await tester.enterText(find.byKey(const Key('bugReportMessage')), 'Quiero un modo oscuro');
    await tester.tap(find.text('Enviar'));
    await tester.pumpAndSettle();

    expect(repo.sent.single.kind, BugReportKind.idea);
    expect(repo.sent.single.message, 'Quiero un modo oscuro');
    expect(find.text('home'), findsOneWidget);
    expect(find.text('Gracias. Recibimos tu reporte.'), findsOneWidget);
  });

  testWidgets('a validation failure shows under the field and stays', (tester) async {
    final repo = _FakeRepo(
      const Err(ValidationFailure({kBugReportMessageField: 'Escribe al menos 10 caracteres'})),
    );
    await pumpPage(tester, repo);

    await tester.enterText(find.byKey(const Key('bugReportMessage')), 'corto');
    await tester.tap(find.text('Enviar'));
    await tester.pumpAndSettle();

    expect(find.text('Escribe al menos 10 caracteres'), findsOneWidget);
    expect(find.text('home'), findsNothing);
  });

  testWidgets('no connection shows a message and keeps the text', (tester) async {
    final repo = _FakeRepo(const Err(NetworkFailure()));
    await pumpPage(tester, repo);

    await tester.enterText(find.byKey(const Key('bugReportMessage')), 'La app se cierra al abrir');
    await tester.tap(find.text('Enviar'));
    await tester.pumpAndSettle();

    expect(find.text(const NetworkFailure().message), findsOneWidget);
    expect(find.text('La app se cierra al abrir'), findsOneWidget);
  });
}
