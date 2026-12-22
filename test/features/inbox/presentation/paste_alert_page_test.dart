import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/inbox/presentation/paste_alert_args.dart';
import 'package:finan_app/features/inbox/presentation/paste_alert_page.dart';
import 'package:finan_app/features/inbox/providers.dart';
import 'package:finan_app/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_image_text_reader.dart';
import 'fake_share_inbox.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  Future<AppDatabase> pumpPage(
    WidgetTester tester, {
    PasteAlertArgs? args,
    FakeShareInbox? share,
    FakeImageTextReader? reader,
  }) async {
    final db = AppDatabase(NativeDatabase.memory());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          if (share != null) shareInboxProvider.overrideWithValue(share),
          if (reader != null) imageTextReaderProvider.overrideWithValue(reader),
        ],
        child: MaterialApp(
          locale: const Locale('es'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: PasteAlertPage(args: args),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    return db;
  }

  Future<void> close(WidgetTester tester, AppDatabase db) async {
    await tester.pumpWidget(const SizedBox());
    var done = false;
    db.close().then((_) => done = true).ignore();
    for (var i = 0; i < 50 && !done; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  String fieldText(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField)).controller!.text;

  AppLocalizations l10n(WidgetTester tester) =>
      AppLocalizations.of(tester.element(find.byType(PasteAlertPage)));

  testWidgets('text args prefill the field', (tester) async {
    final db = await pumpPage(tester, args: const PasteAlertArgs.text('RD\$ 500 Consumo'));
    expect(find.text('RD\$ 500 Consumo'), findsOneWidget);
    expect(fieldText(tester), 'RD\$ 500 Consumo');
    await close(tester, db);
  });

  testWidgets('long shared text is cut to 10000 chars', (tester) async {
    final db = await pumpPage(tester, args: PasteAlertArgs.text('a' * 12000));
    expect(fieldText(tester).length, 10000);
    await close(tester, db);
  });

  testWidgets('shared image args read the image and fill the field', (tester) async {
    final share = FakeShareInbox(readResult: const Ok('RD\$ 900'));
    final db = await pumpPage(tester, args: const PasteAlertArgs.sharedImage(), share: share);
    expect(share.readCalls, 1);
    expect(fieldText(tester), 'RD\$ 900');
    expect(find.text(l10n(tester).inboxOcrCheckNumbers), findsOneWidget);
    await close(tester, db);
  });

  testWidgets('shared image with no text shows a message and keeps the field', (tester) async {
    final share = FakeShareInbox(readResult: const Err(ImageTextFailure(ImageTextError.noText)));
    final db = await pumpPage(tester, args: const PasteAlertArgs.sharedImage(), share: share);
    expect(find.text(l10n(tester).inboxShareNoText), findsOneWidget);
    expect(fieldText(tester), isEmpty);
    expect(find.text(l10n(tester).inboxOcrCheckNumbers), findsNothing);
    await close(tester, db);
  });

  testWidgets('releases the image reader when the page goes away', (tester) async {
    final reader = FakeImageTextReader();
    final db = await pumpPage(tester, reader: reader);
    await tester.pumpWidget(const SizedBox());
    expect(reader.releaseCalls, 1);
    await close(tester, db);
  });
}
