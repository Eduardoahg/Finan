import 'package:material_ui/material_ui.dart';

import '../theme/motion.dart';

/// Rebuilds [builder] while a bar or chart grows from zero to [value] (a
/// share of the whole, never money), and again when [value] changes.
class Growing extends StatelessWidget {
  const Growing({super.key, this.value = 1, required this.builder});

  final double value;
  final Widget Function(BuildContext context, double value) builder;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: value),
    duration: Motion.of(context, Motion.slow),
    curve: Motion.curve,
    builder: (context, value, _) => builder(context, value),
  );
}

/// Progress bar that fills up to [percent].
class GrowingProgressBar extends StatelessWidget {
  const GrowingProgressBar({
    super.key,
    required this.percent,
    required this.color,
    required this.backgroundColor,
    required this.minHeight,
  });

  final int percent;
  final Color color;
  final Color backgroundColor;
  final double minHeight;

  @override
  Widget build(BuildContext context) => Growing(
    value: percent / 100,
    builder: (context, value) => LinearProgressIndicator(
      value: value,
      color: color,
      backgroundColor: backgroundColor,
      minHeight: minHeight,
      // Screen readers get the final figure from the start.
      semanticsValue: '$percent%',
    ),
  );
}
