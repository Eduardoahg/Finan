import 'package:material_ui/material_ui.dart';

import '../result/result.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'entrance.dart';

/// Friendly empty state with an optional call to action.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.wrapAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Wraps the action button, e.g. to mark where it is.
  final Widget Function(Widget button)? wrapAction;

  static Widget _plain(Widget button) => button;

  @override
  Widget build(BuildContext context) {
    final colors = context.finanColors;
    final text = Theme.of(context).textTheme;
    // Scrolls when it does not fit: large text on a small phone.
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Insets.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          // It only fades: the tutorial measures where the button is.
          child: Entrance(
            rise: 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 40, color: colors.textSecondary),
                const SizedBox(height: Insets.lg),
                Text(title, style: text.titleMedium, textAlign: TextAlign.center),
                const SizedBox(height: Insets.sm),
                Text(message, style: text.bodySmall, textAlign: TextAlign.center),
                if (actionLabel != null && onAction != null) ...[
                  const SizedBox(height: Insets.xl),
                  (wrapAction ?? _plain)(
                    FilledButton(onPressed: onAction, child: Text(actionLabel!)),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Small uppercase-free section label used above groups.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(Insets.xs, Insets.xl, Insets.xs, Insets.sm),
      child: Row(
        children: [
          Expanded(child: Text(text, style: Theme.of(context).textTheme.labelSmall)),
          ?trailing,
        ],
      ),
    );
  }
}

/// Circle with an icon tinted by a palette color.
class TokenAvatar extends StatelessWidget {
  const TokenAvatar({super.key, required this.icon, required this.color, this.size = 40});

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      child: Icon(icon, size: size * 0.5, color: color),
    );
  }
}

/// Centered column limited to a comfortable reading width.
class ConstrainedContent extends StatelessWidget {
  const ConstrainedContent({
    super.key,
    required this.child,
    this.maxWidth = Breakpoints.formMaxWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}

/// Palette picker for accounts and categories.
class ColorTokenPicker extends StatelessWidget {
  const ColorTokenPicker({super.key, required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.finanColors;
    return Wrap(
      spacing: Insets.sm,
      runSpacing: Insets.sm,
      children: [
        for (final token in FinanColors.paletteTokens)
          Semantics(
            label: 'Color $token',
            selected: token == value,
            button: true,
            child: InkWell(
              onTap: () => onChanged(token),
              borderRadius: BorderRadius.circular(Radii.md),
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: colors.token(token),
                  borderRadius: BorderRadius.circular(Radii.md),
                  border: Border.all(
                    color: token == value ? colors.textPrimary : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: token == value
                    ? Icon(Icons.check, size: 18, color: colors.background)
                    : null,
              ),
            ),
          ),
      ],
    );
  }
}

/// Shows a non-validation failure as a snackbar. Returns field errors for
/// validation failures so forms can render them inline.
Map<String, String> handleFailure(BuildContext context, Failure failure) {
  if (failure is ValidationFailure) {
    final general = failure.fieldErrors.length == 1
        ? failure.fieldErrors.values.first
        : failure.message;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(general)));
    return failure.fieldErrors;
  }
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(failure.message)));
  return const {};
}

void showMessage(BuildContext context, String message, {SnackBarAction? action}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message), action: action));
}
