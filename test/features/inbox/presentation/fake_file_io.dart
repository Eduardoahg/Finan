import 'dart:typed_data';

import 'package:finan_app/features/backup/presentation/file_io.dart';
import 'package:finan_app/features/inbox/domain/image_text_reader.dart';

/// [FileIo] whose image picker answers with [image], or throws [error].
class FakeFileIo extends FileIo {
  FakeFileIo({this.image, this.error});

  Uint8List? image;
  Object? error;
  int pickCalls = 0;

  @override
  Future<Uint8List?> pickImageBytes({int maxBytes = kMaxImageBytes}) async {
    pickCalls++;
    final e = error;
    if (e != null) throw e;
    return image;
  }
}
