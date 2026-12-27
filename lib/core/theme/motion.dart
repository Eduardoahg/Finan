import 'package:material_ui/material_ui.dart';

/// Motion tokens: short, calm and never in the way of a tap.
abstract final class Motion {
  /// Switching tabs or charts.
  static const Duration quick = Duration(milliseconds: 180);

  /// Pages and cards coming in.
  static const Duration standard = Duration(milliseconds: 260);

  /// Bars that grow and amounts that count.
  static const Duration slow = Duration(milliseconds: 600);

  /// Wait between one card and the next.
  static const Duration stagger = Duration(milliseconds: 45);

  static const Curve curve = Curves.easeOutCubic;

  /// Whether the system asks for no animations.
  static bool isOff(BuildContext context) => MediaQuery.disableAnimationsOf(context);

  /// Runs [start] once the first frames are out. They are the slow ones: a
  /// clock that starts with them has run out before anything is seen.
  static void afterFirstFrames(VoidCallback start, {int frames = 2}) {
    WidgetsBinding.instance
      ..addPostFrameCallback(
        (_) => frames > 1 ? afterFirstFrames(start, frames: frames - 1) : start(),
      )
      ..scheduleFrame();
  }

  /// [duration], or none when the system asks for no animations.
  static Duration of(BuildContext context, Duration duration) =>
      isOff(context) ? Duration.zero : duration;
}

/// Desktop page change: the new page fades in while it rises a little.
class FadeRisePageTransitionsBuilder extends PageTransitionsBuilder {
  const FadeRisePageTransitionsBuilder();

  @override
  Duration get transitionDuration => Motion.standard;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => FadeTransition(
    opacity: animation.drive(CurveTween(curve: Motion.curve)),
    child: SlideTransition(
      position: animation.drive(
        Tween(
          begin: const Offset(0, 0.015),
          end: Offset.zero,
        ).chain(CurveTween(curve: Motion.curve)),
      ),
      child: child,
    ),
  );
}
