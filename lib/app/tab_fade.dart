import 'package:material_ui/material_ui.dart';

import '../core/theme/motion.dart';

/// Fades the content in each time [index] changes.
class TabFade extends StatefulWidget {
  const TabFade({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<TabFade> createState() => _TabFadeState();
}

class _TabFadeState extends State<TabFade> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: Motion.quick, value: 1);
  // Never from zero: a tab that takes long to build would flash empty.
  late final _opacity = _controller.drive(
    Tween<double>(begin: 0.35, end: 1).chain(CurveTween(curve: Motion.curve)),
  );

  @override
  void didUpdateWidget(TabFade old) {
    super.didUpdateWidget(old);
    if (old.index == widget.index || Motion.isOff(context)) return;
    _controller.value = 0;
    Motion.afterFirstFrames(() {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(opacity: _opacity, child: widget.child);
}
