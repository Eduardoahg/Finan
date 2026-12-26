import 'dart:typed_data';

import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/inbox/domain/image_text_reader.dart';

/// A read that found one line of [text].
Result<List<TextLine>> readText(String text) =>
    Ok([TextLine(text, left: 0, top: 0, right: 100, bottom: 20)]);

/// In-memory [ImageTextReader] that answers with a fixed result.
class FakeImageTextReader extends ImageTextReader {
  FakeImageTextReader({
    this.supported = true,
    this.result = const Ok(''),
    this.lines = const Ok([]),
  });

  @override
  final bool supported;
  Result<String> result;
  Result<List<TextLine>> lines;

  int readCalls = 0;
  int releaseCalls = 0;
  Uint8List? lastBytes;

  @override
  Future<Result<String>> read(Uint8List bytes) async {
    readCalls++;
    lastBytes = bytes;
    return result;
  }

  @override
  Future<Result<List<TextLine>>> readLines(Uint8List bytes) async {
    readCalls++;
    lastBytes = bytes;
    return lines;
  }

  @override
  Future<void> release() async => releaseCalls++;
}
