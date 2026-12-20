import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/l10n.dart';
import '../domain/pin_policy.dart';

/// Six dots and a numeric pad. Also takes the digits of a real keyboard.
/// Calls [onCompleted] with the sixth digit and empties itself.
class PinPad extends StatefulWidget {
  const PinPad({required this.onCompleted, this.enabled = true, this.onBiometrics, super.key});

  final ValueChanged<String> onCompleted;
  final bool enabled;

  /// Shows the biometrics button when set.
  final VoidCallback? onBiometrics;

  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> {
  String _pin = '';

  void _add(String digit) {
    if (!widget.enabled) return;
    final pin = _pin + digit;
    if (pin.length < PinPolicy.length) {
      setState(() => _pin = pin);
      return;
    }
    setState(() => _pin = '');
    widget.onCompleted(pin);
  }

  void _remove() {
    if (_pin.isNotEmpty) setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  static final Map<LogicalKeyboardKey, String> _digits = {
    for (final (i, key) in const [
      LogicalKeyboardKey.digit0,
      LogicalKeyboardKey.digit1,
      LogicalKeyboardKey.digit2,
      LogicalKeyboardKey.digit3,
      LogicalKeyboardKey.digit4,
      LogicalKeyboardKey.digit5,
      LogicalKeyboardKey.digit6,
      LogicalKeyboardKey.digit7,
      LogicalKeyboardKey.digit8,
      LogicalKeyboardKey.digit9,
    ].indexed)
      key: '$i',
    for (final (i, key) in const [
      LogicalKeyboardKey.numpad0,
      LogicalKeyboardKey.numpad1,
      LogicalKeyboardKey.numpad2,
      LogicalKeyboardKey.numpad3,
      LogicalKeyboardKey.numpad4,
      LogicalKeyboardKey.numpad5,
      LogicalKeyboardKey.numpad6,
      LogicalKeyboardKey.numpad7,
      LogicalKeyboardKey.numpad8,
      LogicalKeyboardKey.numpad9,
    ].indexed)
      key: '$i',
  };

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    // Layouts where digits need Shift (AZERTY) give them as the character.
    final typed = event.character;
    final digit =
        _digits[event.logicalKey] ??
        (typed != null && RegExp(r'^[0-9]$').hasMatch(typed) ? typed : null);
    if (digit != null) {
      _add(digit);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.backspace) {
      _remove();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.finanColors;
    Widget digit(String d) => _Key(
      key: ValueKey('pin-$d'),
      onPressed: widget.enabled ? () => _add(d) : null,
      child: Text(d, style: AppTextStyles.amountLarge),
    );

    return Focus(
      autofocus: true,
      onKeyEvent: _onKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            container: true,
            label: l10n.lockPinLabel(_pin.length),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < PinPolicy.length; i++)
                  Padding(
                    padding: const EdgeInsets.all(Insets.sm),
                    child: Icon(
                      i < _pin.length ? Icons.circle : Icons.circle_outlined,
                      size: 14,
                      color: i < _pin.length ? colors.textPrimary : colors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: Insets.lg),
          for (final row in const ['123', '456', '789'])
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [for (final d in row.split('')) digit(d)],
            ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.onBiometrics case final ask?)
                _Key(
                  key: const ValueKey('pin-biometrics'),
                  tooltip: l10n.lockBiometricsAction,
                  onPressed: ask,
                  child: const Icon(Icons.fingerprint),
                )
              else
                const _Key(onPressed: null, child: SizedBox.shrink()),
              digit('0'),
              _Key(
                key: const ValueKey('pin-backspace'),
                tooltip: l10n.lockBackspace,
                onPressed: _pin.isEmpty ? null : _remove,
                child: const Icon(Icons.backspace_outlined),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.onPressed, required this.child, this.tooltip, super.key});

  final VoidCallback? onPressed;
  final Widget child;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final button = TextButton(
      style: TextButton.styleFrom(
        fixedSize: const Size(80, 60),
        foregroundColor: context.finanColors.textPrimary,
      ),
      onPressed: onPressed,
      child: child,
    );
    // The pad itself takes the keys: a focused button would also react to them.
    return ExcludeFocus(
      child: Padding(
        padding: const EdgeInsets.all(Insets.xs),
        // Merged, so the name belongs to its own button.
        child: tooltip == null
            ? button
            : MergeSemantics(
                child: Semantics(label: tooltip, child: button),
              ),
      ),
    );
  }
}
