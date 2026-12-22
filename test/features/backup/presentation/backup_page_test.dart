import 'dart:convert';
import 'dart:typed_data';

import 'package:file_saver/file_saver.dart';
import 'package:finan_app/app/app.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/features/backup/domain/backup_cipher.dart';
import 'package:finan_app/features/backup/domain/backup_models.dart';
import 'package:finan_app/features/backup/presentation/file_io.dart';
import 'package:finan_app/features/backup/providers.dart';
import 'package:finan_app/features/inbox/domain/image_text_reader.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../loans/presentation/loan_ui_harness.dart';

/// Keeps what the page saves and gives back what the test left to pick.
class _FakeFiles implements FileIo {
  final List<(String, String)> saved = [];
  String? toPick;
  int? maxBytes;

  @override
  Future<bool> saveText({
    required String name,
    required String extension,
    required String text,
    required MimeType mimeType,
  }) async {
    saved.add(('$name.$extension', text));
    return true;
  }

  @override
  Future<String?> pickText(List<String> extensions, {int maxBytes = kMaxImportBytes}) async {
    this.maxBytes = maxBytes;
    return toPick;
  }

  @override
  Future<Uint8List?> pickImageBytes({int maxBytes = kMaxImageBytes}) async => null;
}

/// The real one works in another isolate, which a widget test cannot wait for.
class _FakeCipher implements BackupCipher {
  @override
  Future<String> encrypt(String backup, String password) async =>
      jsonEncode({'format': 'finan-backup-encrypted', 'password': password, 'backup': backup});

  @override
  Future<Result<String>> decrypt(String file, String password) async {
    final map = jsonDecode(file) as Map<String, dynamic>;
    return map['password'] == password
        ? Ok(map['backup'] as String)
        : const Err(ValidationFailure({'password': 'Contraseña incorrecta o archivo dañado'}));
  }
}

const _password = 'una clave larga';

void main() {
  late _FakeFiles files;

  Future<LoanUiHarness> open(WidgetTester tester) async {
    final h = LoanUiHarness(tester);
    await h.start();
    files = _FakeFiles();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(h.f.db),
          clockProvider.overrideWithValue(h.f.clock),
          fileIoProvider.overrideWithValue(files),
          backupCipherProvider.overrideWithValue(_FakeCipher()),
        ],
        child: const FinanApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Más'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Configuración'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Respaldo').first);
    await tester.pumpAndSettle();
    return h;
  }

  /// The busy bar never stops moving, and the database answers only while the
  /// clock is pumped: wait for the bar to go, then settle.
  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await tester.pump();
    for (var i = 0; i < 100 && find.byType(LinearProgressIndicator).evaluate().isNotEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
  }

  Future<void> typeNew(WidgetTester tester, String first, String second) async {
    await tester.enterText(find.byType(TextField).at(0), first);
    await tester.enterText(find.byType(TextField).at(1), second);
    await tap(tester, 'Guardar respaldo');
  }

  testWidgets('saves a backup that opens with the password', (tester) async {
    final h = await open(tester);
    await tap(tester, 'Respaldo cifrado');
    expect(find.textContaining('nadie podrá abrir este respaldo'), findsOneWidget);
    await typeNew(tester, _password, _password);

    final (name, text) = files.saved.single;
    expect(name, startsWith('finan-respaldo-cifrado-'));
    expect(name, endsWith('.json'));
    final opened = (await _FakeCipher().decrypt(text, _password)).valueOrNull!;
    expect((jsonDecode(opened) as Map)['format'], 'finan-backup');
    expect(find.text('Respaldo guardado'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('refuses a short password and two different ones', (tester) async {
    final h = await open(tester);
    await tap(tester, 'Respaldo cifrado');
    await typeNew(tester, 'corta', 'corta');
    expect(find.text('Usa al menos 10 caracteres'), findsOneWidget);
    await typeNew(tester, _password, '$_password ');
    expect(find.text('Las contraseñas no coinciden'), findsOneWidget);
    expect(files.saved, isEmpty);

    await tap(tester, 'Cancelar');
    expect(files.saved, isEmpty);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    await h.dispose();
  });

  testWidgets('a plain backup asks first', (tester) async {
    final h = await open(tester);
    await tap(tester, 'Respaldo sin cifrar (JSON)');
    await tap(tester, 'Cancelar');
    expect(files.saved, isEmpty);

    await tap(tester, 'Respaldo sin cifrar (JSON)');
    await tap(tester, 'Guardar sin cifrar');
    expect((jsonDecode(files.saved.single.$2) as Map)['format'], 'finan-backup');
    await h.dispose();
  });

  testWidgets('restores an encrypted backup after a wrong password', (tester) async {
    final h = await open(tester);
    await tap(tester, 'Respaldo sin cifrar (JSON)');
    await tap(tester, 'Guardar sin cifrar');
    final plain = files.saved.single.$2;
    files.toPick = await _FakeCipher().encrypt(plain, _password);

    await tap(tester, 'Restaurar respaldo');
    expect(files.maxBytes, kMaxEncryptedBackupBytes);
    await tester.enterText(find.byType(TextField), 'otra clave larga');
    await tap(tester, 'Abrir');
    expect(find.text('Contraseña incorrecta o archivo dañado'), findsOneWidget);

    await tester.enterText(find.byType(TextField), _password);
    await tap(tester, 'Abrir');
    expect(find.text('Contraseña incorrecta o archivo dañado'), findsNothing);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    await h.dispose();
  });

  testWidgets('cancelling the password leaves the page ready', (tester) async {
    final h = await open(tester);
    files.toPick = await _FakeCipher().encrypt('{}', _password);
    await tap(tester, 'Restaurar respaldo');
    await tap(tester, 'Cancelar');
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    await h.dispose();
  });

  testWidgets('a plain backup is restored without a password', (tester) async {
    final h = await open(tester);
    await tap(tester, 'Respaldo sin cifrar (JSON)');
    await tap(tester, 'Guardar sin cifrar');
    files.toPick = files.saved.single.$2;
    await tap(tester, 'Restaurar respaldo');
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    await h.dispose();
  });
}
