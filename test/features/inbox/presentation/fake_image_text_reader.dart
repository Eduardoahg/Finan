import 'dart:typed_data';

import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/inbox/domain/image_text_reader.dart';

/// In-memory [ImageTextReader] that answers with a fixed result.
class FakeImageTextReader extends ImageTextReader {
  FakeImageTextReader({this.supported = true, this.result = const Ok('')});

  @override
  final bool supported;
  Result<String> result;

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
  Future<void> release() async => releaseCalls++;
}
