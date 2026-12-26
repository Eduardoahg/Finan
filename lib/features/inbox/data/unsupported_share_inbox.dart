import '../../../core/result/result.dart';
import '../domain/image_text_reader.dart';
import '../domain/share_inbox.dart';

/// Used where nothing can be shared to Finan.
final class UnsupportedShareInbox implements ShareInbox {
  @override
  bool get supported => false;

  @override
  Future<SharedPayload?> takePending() async => null;

  @override
  Future<Result<List<TextLine>>> readSharedImage() async =>
      const Err(ImageTextFailure(ImageTextError.unreadable));

  @override
  Stream<void> get onShared => const Stream.empty();

  @override
  Future<void> clear() async {}
}
