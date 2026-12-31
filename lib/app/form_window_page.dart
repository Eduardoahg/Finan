import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/motion.dart';

/// Page of a form: the whole screen as usual, or a centered window with the
/// screen behind it when it opens on a wide one.
class FormWindowPage<T> extends MaterialPage<T> {
  const FormWindowPage({
    required super.child,
    super.key,
    super.name,
    super.arguments,
    super.restorationId,
  });

  // The width counts only when it opens: changing the route while the window
  // is resized would lose what was typed.
  @override
  Route<T> createRoute(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= Breakpoints.expanded
      ? _FormWindowRoute<T>(this)
      : super.createRoute(context);
}

class _FormWindowRoute<T> extends PageRoute<T> {
  // With `fullscreenDialog` the app bar shows a cross, not an arrow.
  _FormWindowRoute(FormWindowPage<T> page) : super(settings: page, fullscreenDialog: true);

  static const _maxSize = Size(Breakpoints.formMaxWidth + Insets.xxl, 860);

  @override
  bool get opaque => false;

  @override
  Color get barrierColor => Colors.black54;

  // A click outside must not lose what was typed.
  @override
  bool get barrierDismissible => false;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => Motion.standard;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    // Made narrow meanwhile, it fills the window, with the same widgets.
    final window = MediaQuery.sizeOf(context).width >= Breakpoints.expanded;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.maybePop(context),
      },
      // Has the focus until a field takes it, so that Esc always arrives.
      child: FocusScope(
        autofocus: true,
        child: Padding(
          padding: window ? const EdgeInsets.all(Insets.xl) : EdgeInsets.zero,
          child: Center(
            child: ConstrainedBox(
              constraints: window ? BoxConstraints.loose(_maxSize) : const BoxConstraints.expand(),
              child: Material(
                color: context.finanColors.background,
                borderRadius: BorderRadius.circular(window ? Radii.lg : 0),
                clipBehavior: Clip.antiAlias,
                child: _WindowMessenger(route: this, child: (settings as FormWindowPage<T>).child),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => const FadeRisePageTransitionsBuilder().buildTransitions<T>(
    this,
    context,
    animation,
    secondaryAnimation,
    child,
  );
}

/// Shows in the window only the messages of its own form: one of the screen
/// behind would cover its buttons. Once closed, they go to that screen.
class _WindowMessenger extends ScaffoldMessenger {
  const _WindowMessenger({required this.route, required super.child});

  final Route<Object?> route;

  @override
  ScaffoldMessengerState createState() => _WindowMessengerState();
}

class _WindowMessengerState extends ScaffoldMessengerState {
  late ScaffoldMessengerState _behind;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _behind = ScaffoldMessenger.of(context);
  }

  @override
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showSnackBar(
    SnackBar snackBar, {
    AnimationStyle? snackBarAnimationStyle,
  }) {
    if ((widget as _WindowMessenger).route.isActive) {
      return super.showSnackBar(snackBar, snackBarAnimationStyle: snackBarAnimationStyle);
    }
    _behind.hideCurrentSnackBar();
    return _behind.showSnackBar(snackBar, snackBarAnimationStyle: snackBarAnimationStyle);
  }
}
