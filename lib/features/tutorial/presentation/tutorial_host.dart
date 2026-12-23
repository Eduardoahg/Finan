import 'dart:async' show unawaited;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_lock/providers.dart';
import '../providers.dart';
import 'tutorial_overlay.dart';

/// Puts the tutorial over the main screens. It lives inside them, so sign-in,
/// the account setup, the PIN and the dialogs always stay above it.
class TutorialHost extends ConsumerStatefulWidget {
  const TutorialHost({required this.onTab, required this.child, super.key});

  /// Shows a tab of the main navigation at its start page.
  final ValueChanged<int> onTab;
  final Widget child;

  @override
  ConsumerState<TutorialHost> createState() => _TutorialHostState();
}

class _TutorialHostState extends ConsumerState<TutorialHost> {
  @override
  void initState() {
    super.initState();
    unawaited(ref.read(tutorialProvider.notifier).startIfUnseen());
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(tutorialProvider, (_, step) {
      if (step?.tab case final tab?) widget.onTab(tab);
    });
    final step = ref.watch(tutorialProvider);
    final visible = step != null && !ref.watch(isAppLockedProvider);
    return PopScope(
      canPop: !visible,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && visible) ref.read(tutorialProvider.notifier).back();
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          ExcludeFocus(excluding: visible, child: widget.child),
          if (visible) BlockSemantics(child: TutorialOverlay(step: step)),
        ],
      ),
    );
  }
}
