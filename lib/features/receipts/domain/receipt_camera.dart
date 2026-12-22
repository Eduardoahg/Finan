import 'dart:typed_data';

import '../../../core/result/result.dart';

/// Takes the photo of a receipt with the camera app. The photo is never kept.
abstract interface class ReceiptCamera {
  bool get supported;

  /// The photo, or null when the user cancels.
  Future<Result<Uint8List?>> takePhoto();
}
