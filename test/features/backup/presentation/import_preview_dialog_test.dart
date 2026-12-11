import 'package:finan_app/core/theme/app_theme.dart';
import 'package:finan_app/features/backup/domain/backup_models.dart';
import 'package:finan_app/features/backup/presentation/import_preview_dialog.dart';
import 'package:finan_app/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<AppLocalizations> _pump(WidgetTester tester, ImportSummary summary) async {
  late AppLocalizations l10n;
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      locale: const Locale('es'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) {
          l10n = context.l10n;
          return Scaffold(body: ImportPreviewDialog(summary: summary));
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
  return l10n;
}

void main() {
  testWidgets('warns before replacing local loan movements (R32)', (tester) async {
    final summary = ImportSummary(ImportMode.merge)
      ..table('transactions').updated = 2
      ..replacedLoans['a'] = (payments: 2, transactions: 3)
      ..replacedLoans['b'] = (payments: 1, transactions: 2);
    final l10n = await _pump(tester, summary);

    expect(find.text(l10n.backupImportLoansReplaced(2, 3, 5)), findsOneWidget);
    expect(
      importResultMessage(l10n, summary),
      allOf(contains('0'), contains(l10n.backupImportedLoansReplaced(2, 3, 5))),
    );
  });

  testWidgets('no warning when no local loan is replaced', (tester) async {
    final summary = ImportSummary(ImportMode.merge)..table('accounts').inserted = 1;
    final l10n = await _pump(tester, summary);

    expect(
      find.textContaining(l10n.backupImportLoansReplaced(1, 1, 1).substring(0, 12)),
      findsNothing,
    );
    expect(importResultMessage(l10n, summary), l10n.backupImported(1, 0));
  });
}
