import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/motion.dart';

/// Fades its child in once, when it first appears. The child can be tapped
/// from the first frame.
class Entrance extends StatefulWidget {
  const Entrance({super.key, required this.child, this.order = 0, this.rise = Insets.md});

  final Widget child;

  /// Position in its group: later ones start a little after.
  final int order;

  /// How far below its place it starts; 0 only fades.
  final double rise;

  @override
  State<Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<Entrance> with SingleTickerProviderStateMixin {
  static const _maxOrder = 6;

  late final AnimationController _controller;
  late final Animation<double> _progress;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    final wait = Motion.stagger * widget.order.clamp(0, _maxOrder);
    final total = wait + Motion.standard;
    _controller = AnimationController(vsync: this, duration: total);
    _progress = _controller.drive(
      CurveTween(
        curve: Interval(wait.inMilliseconds / total.inMilliseconds, 1, curve: Motion.curve),
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.isOff(context)) {
      _controller.value = 1;
    } else if (!_started) {
      _started = true;
      Motion.afterFirstFrames(() {
        if (mounted && _controller.isDismissed) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _progress,
    child: AnimatedBuilder(
      animation: _progress,
      builder: (context, child) =>
          Transform.translate(offset: Offset(0, widget.rise * (1 - _progress.value)), child: child),
      child: widget.child,
    ),
  );
}
