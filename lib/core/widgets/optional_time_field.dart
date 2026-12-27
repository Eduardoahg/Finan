import 'package:material_ui/material_ui.dart';

/// Tappable field for an optional time of day, in minutes since midnight.
/// Null shows only the label; a clear button removes a chosen time.
class OptionalTimeField extends StatelessWidget {
  const OptionalTimeField({
    super.key,
    required this.label,
    required this.clearTooltip,
    required this.value,
    required this.onChanged,
    this.helperText,
    this.errorText,
    this.initialMinute = 9 * 60,
  });

  final String label;
  final String clearTooltip;
  final int? value;
  final ValueChanged<int?> onChanged;
  final String? helperText;
  final String? errorText;

  /// Where the picker opens while there is no [value].
  final int initialMinute;

  /// [minute] since midnight as text, in the format of the app's language.
  static String format(BuildContext context, int minute) =>
      MaterialLocalizations.of(context)
          .formatTimeOfDay(TimeOfDay(hour: minute ~/ 60, minute: minute % 60));

  @override
  Widget build(BuildContext context) {
    final minute = value;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () async {
        final start = minute ?? initialMinute;
        final picked = await showTimePicker(
          context: context,
          initialTime: TimeOfDay(hour: start ~/ 60, minute: start % 60),
        );
        if (picked != null) onChanged(picked.hour * 60 + picked.minute);
      },
      child: InputDecorator(
        isEmpty: minute == null,
        decoration: InputDecoration(
          labelText: label,
          helperText: helperText,
          helperMaxLines: 3,
          errorText: errorText,
          suffixIcon: minute == null
              ? const Icon(Icons.schedule_outlined, size: 18)
              : IconButton(
                  tooltip: clearTooltip,
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () => onChanged(null),
                ),
        ),
        child: minute == null ? null : Text(format(context, minute)),
      ),
    );
  }
}
