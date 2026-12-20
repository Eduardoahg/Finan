import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/l10n.dart';
import '../domain/pin_policy.dart';
import 'pin_pad.dart';

/// Asks for a new PIN twice and gives it to [onChosen].
class NewPinEntry extends StatefulWidget {
  const NewPinEntry({required this.onChosen, this.busy = false, this.error, super.key});

  final ValueChanged<String> onChosen;
  final bool busy;

  /// Problem of the last [onChosen], such as a failed save.
  final String? error;

  @override
  State<NewPinEntry> createState() => _NewPinEntryState();
}

class _NewPinEntryState extends State<NewPinEntry> {
  String? _first;
  String? _problem;

  void _completed(String pin) {
    final l10n = context.l10n;
    final first = _first;
    setState(() {
      _problem = null;
      if (first == null) {
        if (PinPolicy.check(pin) == null) {
          _first = pin;
        } else {
          _problem = l10n.newPinWeak;
        }
      } else {
        _first = null;
        if (pin != first) _problem = l10n.newPinMismatch;
      }
    });
    if (first != null && pin == first) widget.onChosen(pin);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final problem = _problem ?? (_first == null ? widget.error : null);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _first == null ? l10n.newPinTitle : l10n.newPinRepeat,
          style: text.titleMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: Insets.sm),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: widget.busy
              ? const Center(child: SizedBox(width: 160, child: LinearProgressIndicator()))
              : problem == null
              ? null
              : Semantics(
                  liveRegion: true,
                  child: Text(
                    problem,
                    textAlign: TextAlign.center,
                    style: text.bodyMedium?.copyWith(color: context.finanColors.error),
                  ),
                ),
        ),
        PinPad(enabled: !widget.busy, onCompleted: _completed),
      ],
    );
  }
}
