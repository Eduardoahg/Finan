import 'dart:async';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/theme/app_theme.dart';
import 'package:finan_app/core/utils/dates.dart';
import 'package:finan_app/features/backup/presentation/file_io.dart';
import 'package:finan_app/features/inbox/domain/image_text_reader.dart';
import 'package:finan_app/features/inbox/providers.dart';
import 'package:finan_app/features/receipts/domain/receipt_camera.dart';
import 'package:finan_app/features/receipts/providers.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:finan_app/features/transactions/presentation/transaction_form_page.dart';
import 'package:finan_app/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../inbox/presentation/fake_file_io.dart';
import '../../inbox/presentation/fake_image_text_reader.dart';

class FakeCamera implements ReceiptCamera {
  FakeCamera({this.supported = false, this.photo = const Ok(null)});

  @override
  final bool supported;
  final Result<Uint8List?> photo;
  int calls = 0;

  @override
  Future<Result<Uint8List?>> takePhoto() async {
    calls++;
    return photo;
  }
}

/// Answers only when the test completes [gate].
class SlowReader extends FakeImageTextReader {
  final gate = Completer<Result<List<TextLine>>>();

  @override
  Future<Result<List<TextLine>>> readLines(Uint8List bytes) => gate.future;
}

/// One line per row, 40 px apart.
Ok<List<TextLine>> rows(List<String> texts) => Ok([
  for (final (i, text) in texts.indexed)
    TextLine(text, left: 0, top: i * 40.0, right: 300, bottom: i * 40.0 + 20),
]);

final receipt = rows(['Tienda Ejemplo', 'Fecha 05/01/2026', 'SUBTOTAL 1,059.32', 'TOTAL 1,250.00']);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final image = Uint8List.fromList([1]);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> run(
    WidgetTester tester,
    Future<void> Function() body, {
    FakeImageTextReader? reader,
    FakeCamera? camera,
    FakeFileIo? files,
    TransactionFormPage page = const TransactionFormPage(),
  }) async {
    final db = AppDatabase(NativeDatabase.memory());
    await db
        .into(db.accounts)
        .insert(
          AccountsCompanion.insert(
            id: 'a1',
            createdAt: 1,
            updatedAt: 1,
            name: 'Banco',
            type: 'checking',
            currencyCode: 'DOP',
            openingDate: '2025-12-01',
          ),
        );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          imageTextReaderProvider.overrideWithValue(reader ?? FakeImageTextReader(lines: receipt)),
          receiptCameraProvider.overrideWithValue(camera ?? FakeCamera()),
          fileIoProvider.overrideWithValue(files ?? FakeFileIo(image: image)),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('es'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: page,
        ),
      ),
    );
    await settle(tester);
    await body();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 50));
    await db.close();
  }

  final scan = find.text('Escanear factura');
  Finder field(String label) => find.widgetWithText(TextField, label);
  String textOf(WidgetTester tester, String label) =>
      tester.widget<TextField>(field(label)).controller!.text;

  Future<void> tapScan(WidgetTester tester) async {
    await tester.tap(scan);
    await settle(tester);
  }

  testWidgets('fills amount, date and merchant and saves nothing', (tester) async {
    await run(tester, () async {
      await tapScan(tester);
      expect(textOf(tester, 'Monto').replaceAll(',', ''), '1250.00');
      expect(textOf(tester, 'Comercio (opcional)'), 'Tienda Ejemplo');
      expect(find.text(LocalDates.short(DateTime(2026, 1, 5))), findsOneWidget);
      expect(find.text('Revisa el monto y la fecha antes de guardar.'), findsOneWidget);
      expect(find.text('Nuevo movimiento'), findsOneWidget);
    });
  });

  testWidgets('asks before replacing and can keep what was typed', (tester) async {
    await run(tester, () async {
      await tester.enterText(field('Monto'), '99');
      await tapScan(tester);
      await tester.tap(find.text('Dejar como está'));
      await settle(tester);
      expect(textOf(tester, 'Monto'), '99');
      expect(textOf(tester, 'Comercio (opcional)'), isEmpty);

      await tapScan(tester);
      await tester.tap(find.text('Reemplazar'));
      await settle(tester);
      expect(textOf(tester, 'Monto').replaceAll(',', ''), '1250.00');
    });
  });

  testWidgets('says what is missing and leaves that field alone', (tester) async {
    await run(tester, reader: FakeImageTextReader(lines: rows(['Tienda Ejemplo'])), () async {
      await tester.enterText(field('Monto'), '99');
      await tapScan(tester);
      expect(textOf(tester, 'Monto'), '99');
      expect(textOf(tester, 'Comercio (opcional)'), 'Tienda Ejemplo');
      expect(find.textContaining('No encontramos: el monto, la fecha.'), findsOneWidget);
    });
  });

  testWidgets('a total in another currency is not filled', (tester) async {
    await run(tester, reader: FakeImageTextReader(lines: rows([r'TOTAL US$ 20.80'])), () async {
      await tapScan(tester);
      expect(textOf(tester, 'Monto'), isEmpty);
      expect(find.textContaining('El total está en USD y la cuenta en DOP'), findsOneWidget);
    });
  });

  testWidgets('failures and cancelling leave the form as it was', (tester) async {
    final reader = FakeImageTextReader(lines: const Err(ImageTextFailure(ImageTextError.noText)));
    final files = FakeFileIo(image: image);
    await run(tester, reader: reader, files: files, () async {
      await tapScan(tester);
      expect(find.textContaining('No pudimos leer datos'), findsOneWidget);
      files.image = null;
      await tapScan(tester);
      expect(find.textContaining('No pudimos leer datos'), findsNothing);
      expect(textOf(tester, 'Monto'), isEmpty);
      expect(reader.readCalls, 1);
    });
  });

  testWidgets('with a camera it offers the photo first', (tester) async {
    final camera = FakeCamera(supported: true, photo: Ok(image));
    final files = FakeFileIo(image: image);
    await run(tester, camera: camera, files: files, () async {
      await tapScan(tester);
      await tester.tap(find.text('Tomar foto'));
      await settle(tester);
      expect((camera.calls, files.pickCalls), (1, 0));
      expect(textOf(tester, 'Comercio (opcional)'), 'Tienda Ejemplo');
    });
  });

  testWidgets('a camera failure suggests picking an image', (tester) async {
    final camera = FakeCamera(
      supported: true,
      photo: const Err(ImageTextFailure(ImageTextError.unreadable)),
    );
    await run(tester, camera: camera, () async {
      await tapScan(tester);
      await tester.tap(find.text('Tomar foto'));
      await settle(tester);
      expect(find.textContaining('Prueba con «Elegir imagen»'), findsOneWidget);
    });
  });

  testWidgets('changing the kind while reading drops the result', (tester) async {
    final reader = SlowReader();
    await run(tester, reader: reader, () async {
      FilledButton save() =>
          tester.widget(find.widgetWithText(FilledButton, 'Guardar', skipOffstage: false));
      await tester.binding.setSurfaceSize(const Size(800, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tapScan(tester);
      expect(find.text('Leyendo la factura…'), findsOneWidget);
      expect(save().onPressed, isNull);
      await tester.tap(find.text('Ingreso'));
      await settle(tester);
      expect(save().onPressed, isNotNull);
      reader.gate.complete(receipt);
      await settle(tester);
      expect(textOf(tester, 'Monto'), isEmpty);
    });
  });

  testWidgets('closing the page while reading is safe', (tester) async {
    final reader = SlowReader();
    await run(tester, reader: reader, () => tapScan(tester));
    reader.gate.complete(receipt);
    await tester.pump();
    expect(reader.releaseCalls, 1);
  });

  testWidgets('is only offered for a new expense and with a reader', (tester) async {
    await run(tester, () async {
      expect(scan, findsOneWidget);
      await tester.tap(find.text('Ingreso'));
      await settle(tester);
      expect(scan, findsNothing);
    });
    await run(tester, reader: FakeImageTextReader(supported: false), () async {
      expect(scan, findsNothing);
    });
    await run(
      tester,
      page: TransactionFormPage(
        prefill: TransactionDraft(
          kind: TransactionKind.expense,
          accountId: 'a1',
          amountMinor: 100,
          occurredAt: DateTime(2026),
        ),
      ),
      () async => expect(scan, findsNothing),
    );
  });
}
