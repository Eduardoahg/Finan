import 'dart:async' show unawaited;

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/supabase/secure_session_storage.dart';
import 'data/tutorial_store.dart';
import 'domain/tutorial_step.dart';

part 'providers.g.dart';

@Riverpod(keepAlive: true)
TutorialStore tutorialStore(Ref ref) => SecureTutorialStore(FlutterSecureKeyValueStore());

/// Step on screen; null while the tutorial is closed.
@Riverpod(keepAlive: true)
class Tutorial extends _$Tutorial {
  @override
  TutorialStep? build() => null;

  void start() => state = TutorialStep.welcome;

  /// Starts it unless this device already showed it.
  Future<void> startIfUnseen() async {
    if (await ref.read(tutorialStoreProvider).seen()) return;
    if (ref.mounted) state ??= TutorialStep.welcome;
  }

  /// To the next step; after the last one it ends.
  void next() {
    final following = state?.next;
    following == null ? finish() : state = following;
  }

  /// To the step before; from the first one it ends.
  void back() {
    final before = state?.previous;
    before == null ? finish() : state = before;
  }

  /// Done or skipped: it does not show by itself again.
  void finish() {
    state = null;
    unawaited(ref.read(tutorialStoreProvider).markSeen());
  }
}
