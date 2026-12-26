import 'dart:async';

import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/inbox/domain/image_text_reader.dart';
import 'package:finan_app/features/inbox/domain/share_inbox.dart';

/// In-memory [ShareInbox]: hands out [pending] once and reads fixed image lines.
class FakeShareInbox implements ShareInbox {
  FakeShareInbox({this.supported = true, this.pending, this.readResult = const Ok([])});

  @override
  final bool supported;
  SharedPayload? pending;
  Result<List<TextLine>> readResult;

  int takeCalls = 0;
  int readCalls = 0;
  int clearCalls = 0;
  final _controller = StreamController<void>.broadcast();

  /// Simulates a share arriving while the app is running.
  void emitShared(SharedPayload payload) {
    pending = payload;
    _controller.add(null);
  }

  @override
  Future<SharedPayload?> takePending() async {
    takeCalls++;
    final p = pending;
    pending = null;
    return p;
  }

  @override
  Future<Result<List<TextLine>>> readSharedImage() async {
    readCalls++;
    return readResult;
  }

  @override
  Future<void> clear() async {
    clearCalls++;
    pending = null;
  }

  @override
  Stream<void> get onShared => _controller.stream;
}
