import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/tutorial_step.dart';

/// Where the buttons of the tutorial are now.
class TutorialTargets {
  final _parts = <TutorialStep, Map<BuildContext, EdgeInsets>>{};

  void _add(TutorialStep step, BuildContext context, EdgeInsets margin) =>
      _parts.putIfAbsent(step, () => {})[context] = margin;

  void _remove(TutorialStep step, BuildContext context) => _parts[step]?.remove(context);

  /// Scrolls the button of [step] into view.
  void reveal(TutorialStep step) {
    for (final context in (_parts[step] ?? const {}).keys) {
      if (Scrollable.maybeOf(context) != null) Scrollable.ensureVisible(context, alignment: 0.5);
    }
  }

  /// Area of [step] on the screen, joining its parts (icon and label); null
  /// when it is not there.
  Rect? areaOf(TutorialStep step) {
    Rect? area;
    for (final MapEntry(key: context, value: margin) in (_parts[step] ?? const {}).entries) {
      final box = context.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize || box.size.isEmpty) continue;
      final part = MatrixUtils.transformRect(
        box.getTransformTo(null),
        margin.inflateRect(Offset.zero & box.size),
      );
      area = area?.expandToInclude(part) ?? part;
    }
    return area;
  }
}

final tutorialTargetsProvider = Provider<TutorialTargets>((_) => TutorialTargets());

/// Marks [child] as the button that [step] points at. It changes nothing in
/// how it looks or works.
class TutorialTarget extends ConsumerStatefulWidget {
  const TutorialTarget({
    required this.step,
    required this.child,
    this.margin = EdgeInsets.zero,
    super.key,
  });

  final TutorialStep step;
  final Widget child;

  /// Lit around [child], when what it belongs to is bigger than itself.
  final EdgeInsets margin;

  @override
  ConsumerState<TutorialTarget> createState() => _TutorialTargetState();
}

class _TutorialTargetState extends ConsumerState<TutorialTarget> {
  late final TutorialTargets _targets = ref.read(tutorialTargetsProvider);

  @override
  void initState() {
    super.initState();
    _targets._add(widget.step, context, widget.margin);
  }

  @override
  void didUpdateWidget(TutorialTarget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.step == widget.step && oldWidget.margin == widget.margin) return;
    _targets
      .._remove(oldWidget.step, context)
      .._add(widget.step, context, widget.margin);
  }

  @override
  void dispose() {
    _targets._remove(widget.step, context);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
