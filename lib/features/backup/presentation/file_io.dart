import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/logging/app_logger.dart';
import '../../inbox/domain/image_text_reader.dart' show kMaxImageBytes;
import '../domain/backup_models.dart';

part 'file_io.g.dart';

@Riverpod(keepAlive: true)
FileIo fileIo(Ref ref) => const FileIo();

/// Thin wrapper over the platform file dialogs (Android, Windows, Web).
class FileIo {
  const FileIo();

  /// Asks where to save [text]. Returns false when cancelled or failed.
  Future<bool> saveText({
    required String name,
    required String extension,
    required String text,
    required MimeType mimeType,
  }) async {
    try {
      final bytes = Uint8List.fromList(utf8.encode(text));
      final path = await FileSaver.instance.saveAs(
        name: name,
        bytes: bytes,
        fileExtension: extension,
        mimeType: mimeType,
      );
      return path != null;
    } on Object catch (error, stack) {
      AppLogger.error('Saving file failed', error, stack);
      return false;
    }
  }

  /// Lets the user pick an image. Returns null when cancelled; throws
  /// [FormatException] for images over [maxBytes].
  Future<Uint8List?> pickImageBytes({int maxBytes = kMaxImageBytes}) async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['png', 'jpg', 'jpeg', 'webp'],
    );
    if (file == null) return null;
    final length = await file.length();
    if (length != null && length > maxBytes) {
      throw const FormatException('La imagen es demasiado grande');
    }
    final bytes = await file.readAsBytes();
    if (bytes.length > maxBytes) {
      throw const FormatException('La imagen es demasiado grande');
    }
    return bytes;
  }

  /// Lets the user pick a text file. Returns null when cancelled; throws
  /// [FormatException] for files that are too big. Non-UTF-8 text is read
  /// as Latin-1.
  Future<String?> pickText(List<String> extensions, {int maxBytes = kMaxImportBytes}) async {
    final file = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: extensions);
    if (file == null) return null;
    final length = await file.length();
    if (length != null && length > maxBytes) {
      throw const FormatException('El archivo es demasiado grande');
    }
    final bytes = await file.readAsBytes();
    if (bytes.length > maxBytes) {
      throw const FormatException('El archivo es demasiado grande');
    }
    try {
      return utf8.decode(bytes);
    } on FormatException {
      // Many bank exports are Windows-1252/Latin-1.
      return latin1.decode(bytes);
    }
  }
}
