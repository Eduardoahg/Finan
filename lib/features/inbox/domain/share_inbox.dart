import '../../../core/result/result.dart';
import 'image_text_reader.dart';

/// What another app shared to Finan.
sealed class SharedPayload {
  const SharedPayload();
}

final class SharedText extends SharedPayload {
  const SharedText(this.text);
  final String text;
}

/// An image waiting on the native side; read it with [ShareInbox.readSharedImage].
final class SharedImage extends SharedPayload {
  const SharedImage();
}

/// Bridge to what other apps share to Finan. Only exists on Android.
abstract interface class ShareInbox {
  bool get supported;

  /// The shared item waiting on the native side, once: it is forgotten after.
  Future<SharedPayload?> takePending();

  /// Lines of the pending shared image with their position. Failures are
  /// [ImageTextFailure].
  Future<Result<List<TextLine>>> readSharedImage();

  /// Fires when something is shared while the app is running.
  Stream<void> get onShared;

  /// Forgets anything shared and not yet taken, so it never reaches another account.
  Future<void> clear();
}
