import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

extension PopOrGo on BuildContext {
  /// Leaves a flow that was pushed on top of its caller: pops back to it, so
  /// shortcut flows opened from another tab stay in that tab. When nothing can
  /// be popped (a deep link on the web), goes to [fallback].
  void popOrGo(String fallback) {
    if (canPop()) {
      pop();
    } else {
      go(fallback);
    }
  }
}
