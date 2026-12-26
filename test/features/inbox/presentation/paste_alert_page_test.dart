import 'dart:async';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/backup/presentation/file_io.dart';
import 'package:finan_app/features/inbox/domain/image_text_reader.dart'
    show TextLine, kMaxImageBytes;
import 'package:finan_app/features/inbox/domain/inbox_repository.dart';
import 'package:finan_app/features/inbox/presentation/paste_alert_args.dart';
import 'package:finan_app/features/inbox/presentation/paste_alert_incoming.dart';
import 'package:finan_app/features/inbox/presentation/paste_alert_page.dart';
import 'package:finan_app/features/inbox/providers.dart';
import 'package:finan_app/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_file_io.dart';
import 'fake_image_text_reader.dart';
import 'fake_share_inbox.dart';

/// Lets a test hand the page new args after it is already open.
final argsNotifier = ValueNotifier<PasteAlertArgs?>(null);

class Host extends StatelessWidget {
  const Host({this.args, super.key});
  final PasteAlertArgs? args;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<PasteAlertArgs?>(
    valueListenable: argsNotifier,
    builder: (_, v, _) => PasteAlertPage(args: v),
  );
}

/// The movement table of a screenshot, with two cells wrapped onto two lines.
const popularTable = [
  TextLine('Monto', left: 20, top: 100, right: 80, bottom: 120),
  TextLine('Moneda', left: 130, top: 100, right: 200, bottom: 120),
  TextLine('Fecha', left: 250, top: 100, right: 310, bottom: 120),
  TextLine('Comercio', left: 370, top: 100, right: 460, bottom: 120),
  TextLine('Estatus', left: 520, top: 100, right: 590, bottom: 120),
  TextLine(r'RD$450.25', left: 20, top: 150, right: 110, bottom: 170),
  TextLine('Peso', left: 130, top: 138, right: 175, bottom: 158),
  TextLine('dominicano', left: 130, top: 162, right: 225, bottom: 182),
  TextLine('15/12/2026', left: 250, top: 150, right: 350, bottom: 170),
  TextLine('TIENDA', left: 370, top: 138, right: 440, bottom: 158),
  TextLine('EJEMPLO', left: 370, top: 162, right: 455, bottom: 182),
  TextLine('Aprobada', left: 520, top: 150, right: 600, bottom: 170),
];
const popularText =
    'Monto | Moneda | Fecha | Comercio | Estatus\n'
    r'RD$450.25 | Peso dominicano | 15/12/2026 | TIENDA EJEMPLO | Aprobada';

/// Records `addFromPaste`; nothing else is expected to be called.
class _RecordingRepo implements InboxRepository {
  int pasteCalls = 0;

  @override
  Future<Result<PasteOutcome>> addFromPaste(String text) async {
    pasteCalls++;
    return const Ok(NoAmount());
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  Future<AppDatabase> pumpPage(
    WidgetTester tester, {
    PasteAlertArgs? args,
    FakeShareInbox? share,
    FakeImageTextReader? reader,
    FakeFileIo? files,
    InboxRepository? repo,
  }) async {
    argsNotifier.value = args;
    final db = AppDatabase(NativeDatabase.memory());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          if (share != null) shareInboxProvider.overrideWithValue(share),
          if (reader != null) imageTextReaderProvider.overrideWithValue(reader),
          if (files != null) fileIoProvider.overrideWithValue(files),
          if (repo != null) inboxRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp(
          locale: const Locale('es'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Host(args: args),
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
    final share = FakeShareInbox(readResult: readText('RD\$ 900'));
    final db = await pumpPage(tester, args: PasteAlertArgs.sharedImage(), share: share);
    expect(share.readCalls, 1);
    expect(fieldText(tester), 'RD\$ 900');
    expect(find.text(l10n(tester).inboxOcrCheckNumbers), findsOneWidget);
    await close(tester, db);
  });

  testWidgets('shared image with no text shows a message and keeps the field', (tester) async {
    final share = FakeShareInbox(readResult: const Err(ImageTextFailure(ImageTextError.noText)));
    final db = await pumpPage(tester, args: PasteAlertArgs.sharedImage(), share: share);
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

  final png = Uint8List.fromList([1, 2, 3]);

  Future<void> tapOcr(WidgetTester tester) async {
    await tester.tap(find.text(l10n(tester).inboxOcrButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('the screenshot button is hidden when unsupported', (tester) async {
    final db = await pumpPage(tester, reader: FakeImageTextReader(supported: false));
    expect(find.text(l10n(tester).inboxOcrButton), findsNothing);
    await close(tester, db);
  });

  testWidgets('reading a screenshot fills the field and shows the check notice', (tester) async {
    final reader = FakeImageTextReader(lines: readText('RD\$ 250 Compra'));
    final db = await pumpPage(
      tester,
      reader: reader,
      files: FakeFileIo(image: png),
    );
    await tapOcr(tester);
    expect(reader.lastBytes, png);
    expect(fieldText(tester), 'RD\$ 250 Compra');
    expect(find.text(l10n(tester).inboxOcrCheckNumbers), findsOneWidget);
    await close(tester, db);
  });

  testWidgets('a screenshot of the Popular table fills one row', (tester) async {
    final db = await pumpPage(
      tester,
      reader: FakeImageTextReader(lines: const Ok(popularTable)),
      files: FakeFileIo(image: png),
    );
    await tapOcr(tester);
    expect(fieldText(tester), popularText);
    await close(tester, db);
  });

  testWidgets('a shared screenshot of the Popular table fills one row', (tester) async {
    final share = FakeShareInbox(readResult: const Ok(popularTable));
    final db = await pumpPage(tester, args: PasteAlertArgs.sharedImage(), share: share);
    expect(fieldText(tester), popularText);
    await close(tester, db);
  });

  testWidgets('cancelling the picker changes nothing', (tester) async {
    final reader = FakeImageTextReader();
    final db = await pumpPage(tester, reader: reader, files: FakeFileIo());
    await tapOcr(tester);
    expect(reader.readCalls, 0);
    expect(fieldText(tester), isEmpty);
    await close(tester, db);
  });

  testWidgets('reading a screenshot over typed text asks before replacing', (tester) async {
    final reader = FakeImageTextReader(lines: readText('de la captura'));
    final db = await pumpPage(
      tester,
      reader: reader,
      files: FakeFileIo(image: png),
    );
    await tester.enterText(find.byType(TextField), 'escrito');
    await tapOcr(tester);
    expect(find.text(l10n(tester).inboxOcrReplaceTitle), findsOneWidget);
    await tester.tap(find.text(l10n(tester).inboxOcrReplaceCancel));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(fieldText(tester), 'escrito');
    await tapOcr(tester);
    await tester.tap(find.text(l10n(tester).inboxOcrReplace));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(fieldText(tester), 'de la captura');
    await close(tester, db);
  });

  testWidgets('a too large image shows its message', (tester) async {
    final db = await pumpPage(
      tester,
      reader: FakeImageTextReader(),
      files: FakeFileIo(error: const FormatException('big')),
    );
    await tapOcr(tester);
    expect(find.text(l10n(tester).inboxOcrTooLarge), findsOneWidget);
    await close(tester, db);
  });

  testWidgets('each reader error shows its message', (tester) async {
    final cases = <ImageTextError, String Function(AppLocalizations)>{
      ImageTextError.unreadable: (l) => l.inboxOcrUnreadable,
      ImageTextError.noText: (l) => l.inboxOcrNoText,
      ImageTextError.noOcrLanguage: (l) => l.inboxOcrNoLanguage,
      ImageTextError.needsConnection: (l) => l.inboxOcrNeedsConnection,
    };
    for (final entry in cases.entries) {
      final reader = FakeImageTextReader(lines: Err(ImageTextFailure(entry.key)));
      final db = await pumpPage(
        tester,
        reader: reader,
        files: FakeFileIo(image: png),
      );
      await tapOcr(tester);
      expect(find.text(entry.value(l10n(tester))), findsOneWidget, reason: '${entry.key}');
      expect(fieldText(tester), isEmpty);
      await close(tester, db);
    }
  });

  testWidgets('shared image errors show their own message too', (tester) async {
    final share = FakeShareInbox(readResult: const Err(ImageTextFailure(ImageTextError.tooLarge)));
    final db = await pumpPage(tester, args: PasteAlertArgs.sharedImage(), share: share);
    expect(find.text(l10n(tester).inboxOcrTooLarge), findsOneWidget);
    await close(tester, db);
  });

  testWidgets('reading a screenshot never adds a pending item', (tester) async {
    final repo = _RecordingRepo();
    final reader = FakeImageTextReader(lines: readText('RD\$ 1'));
    final db = await pumpPage(
      tester,
      reader: reader,
      files: FakeFileIo(image: png),
      repo: repo,
    );
    await tapOcr(tester);
    expect(repo.pasteCalls, 0);
    await close(tester, db);
  });

  testWidgets('a share arriving over typed text asks before replacing', (tester) async {
    final db = await pumpPage(tester);
    await tester.enterText(find.byType(TextField), 'escrito');
    argsNotifier.value = const PasteAlertArgs.text('compartido');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text(l10n(tester).inboxOcrReplaceTitle), findsOneWidget);
    await tester.tap(find.text(l10n(tester).inboxOcrReplaceCancel));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(fieldText(tester), 'escrito');

    argsNotifier.value = const PasteAlertArgs.text('otro');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text(l10n(tester).inboxOcrReplace));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(fieldText(tester), 'otro');
    await close(tester, db);
  });

  testWidgets('a share handed to the open page fills it and keeps one page', (tester) async {
    final db = await pumpPage(tester, args: const PasteAlertArgs.text('uno'));
    ProviderScope.containerOf(tester.element(find.byType(PasteAlertPage)))
        .read(pasteAlertIncomingProvider.notifier)
        .deliver(const PasteAlertArgs.text('dos'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    // Text was typed: it asks before replacing.
    expect(find.text(l10n(tester).inboxOcrReplaceTitle), findsOneWidget);
    await tester.tap(find.text(l10n(tester).inboxOcrReplace));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(fieldText(tester), 'dos');
    await close(tester, db);
  });

  testWidgets('a second shared image while open triggers a new read', (tester) async {
    final share = FakeShareInbox(readResult: readText('RD\$ 1'));
    final db = await pumpPage(tester, args: PasteAlertArgs.sharedImage(), share: share);
    expect(share.readCalls, 1);
    argsNotifier.value = PasteAlertArgs.sharedImage();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    // Same text as before, so no dialog; a new read ran.
    expect(share.readCalls, 2);
    await close(tester, db);
  });

  testWidgets('a shared image arriving mid-read is read right after', (tester) async {
    final share = _GatedShareInbox();
    final db = await pumpPage(tester, args: PasteAlertArgs.sharedImage(), share: share);
    expect(share.readCalls, 1);
    argsNotifier.value = PasteAlertArgs.sharedImage();
    await tester.pump();
    // Still reading the first one: the second is held, not dropped.
    expect(share.readCalls, 1);
    share.gates.first.complete(readText('RD\$ 1'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(fieldText(tester), 'RD\$ 1');
    expect(share.readCalls, 2);
    share.gates.last.complete(readText('RD\$ 1'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(share.readCalls, 2);
    await close(tester, db);
  });

  testWidgets('a shared image arriving while the picker is open is read after it', (tester) async {
    final share = FakeShareInbox(readResult: readText('RD\$ 7'));
    final files = _GatedFileIo();
    final db = await pumpPage(tester, share: share, reader: FakeImageTextReader(), files: files);
    await tapOcr(tester);
    expect(files.pickCalls, 1);
    argsNotifier.value = PasteAlertArgs.sharedImage();
    await tester.pump();
    expect(share.readCalls, 0, reason: 'held while the picker is open');
    files.gate.complete(null); // The person cancels the picker.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(share.readCalls, 1);
    expect(fieldText(tester), 'RD\$ 7');
    await close(tester, db);
  });

  testWidgets('a shared image arriving during a screenshot read is read after, once', (
    tester,
  ) async {
    final share = FakeShareInbox(readResult: readText('RD\$ 8'));
    final gate = Completer<Result<List<TextLine>>>();
    final db = await pumpPage(
      tester,
      share: share,
      reader: _SlowReader(gate),
      files: FakeFileIo(image: png),
    );
    await tapOcr(tester);
    argsNotifier.value = PasteAlertArgs.sharedImage();
    await tester.pump();
    expect(share.readCalls, 0);
    gate.complete(readText('de la captura'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    // The screenshot text stays; the shared image asks before replacing it.
    expect(share.readCalls, 1);
    expect(find.text(l10n(tester).inboxOcrReplaceTitle), findsOneWidget);
    await tester.tap(find.text(l10n(tester).inboxOcrReplaceCancel));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(fieldText(tester), 'de la captura');
    // The queue was drained: nothing reads again later.
    await tester.pump(const Duration(seconds: 1));
    expect(share.readCalls, 1);
    await close(tester, db);
  });

  testWidgets('the screenshot button is disabled while a read is running', (tester) async {
    final gate = Completer<Result<List<TextLine>>>();
    final reader = _SlowReader(gate);
    final db = await pumpPage(
      tester,
      reader: reader,
      files: FakeFileIo(image: png),
    );
    await tapOcr(tester);
    final button = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, l10n(tester).inboxOcrButton),
    );
    expect(button.onPressed, isNull);
    gate.complete(readText('listo'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(fieldText(tester), 'listo');
    await close(tester, db);
  });
}

class _SlowReader extends FakeImageTextReader {
  _SlowReader(this.gate);
  final Completer<Result<List<TextLine>>> gate;

  @override
  Future<Result<List<TextLine>>> readLines(Uint8List bytes) => gate.future;
}

/// Each `readSharedImage` waits for the test to complete its gate.
class _GatedShareInbox extends FakeShareInbox {
  final gates = <Completer<Result<List<TextLine>>>>[];

  @override
  Future<Result<List<TextLine>>> readSharedImage() {
    readCalls++;
    final gate = Completer<Result<List<TextLine>>>();
    gates.add(gate);
    return gate.future;
  }
}

/// The picker stays open until the test completes [gate].
class _GatedFileIo extends FakeFileIo {
  final gate = Completer<Uint8List?>();

  @override
  Future<Uint8List?> pickImageBytes({int maxBytes = kMaxImageBytes}) {
    pickCalls++;
    return gate.future;
  }
}
