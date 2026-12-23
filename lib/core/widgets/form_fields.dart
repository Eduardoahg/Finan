import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../money/currency.dart';
import '../theme/app_text_styles.dart';
import '../utils/dates.dart';

/// Text field for money. Parsing happens on save with `MoneyParser`; this
/// widget only restricts the characters that can be typed.
class AmountField extends StatelessWidget {
  const AmountField({
    super.key,
    required this.controller,
    required this.currency,
    required this.label,
    this.errorText,
    this.helperText,
    this.allowNegative = false,
    this.large = false,
    this.autofocus = false,
    this.enabled = true,
    this.onChanged,
  });

  final TextEditingController controller;
  final Currency? currency;
  final String label;
  final String? errorText;
  final String? helperText;
  final bool allowNegative;
  final bool large;
  final bool autofocus;
  final bool enabled;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final style = large
        ? AppTextStyles.amountHero
        : AppTextStyles.amountMedium.copyWith(fontSize: 16);
    return TextField(
      controller: controller,
      autofocus: autofocus,
      enabled: enabled,
      onChanged: onChanged,
      style: style.copyWith(color: Theme.of(context).colorScheme.onSurface),
      keyboardType: TextInputType.numberWithOptions(decimal: true, signed: allowNegative),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(allowNegative ? r'[0-9.,\-]' : r'[0-9.,]')),
        LengthLimitingTextInputFormatter(24),
      ],
      decoration: InputDecoration(
        labelText: label,
        errorText: errorText,
        helperText: helperText,
        prefixText: currency == null ? null : '${currency!.symbol} ',
        prefixStyle: style.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
    );
  }
}

/// Read-only field that opens a date picker.
class DateField extends StatelessWidget {
  const DateField({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.errorText,
    this.firstDate,
  });

  final DateTime value;
  final ValueChanged<DateTime> onChanged;

  /// Defaults to "Fecha".
  final String? label;
  final String? errorText;

  /// Earliest pickable date; defaults to 1990-01-01.
  final DateTime? firstDate;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () async {
        final first = firstDate ?? DateTime(1990);
        final picked = await showDatePicker(
          context: context,
          initialDate: value.isBefore(first) ? first : value,
          firstDate: first,
          lastDate: DateTime(2100),
        );
        if (picked != null) onChanged(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label ?? context.l10n.commonDate,
          errorText: errorText,
          suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
        ),
        child: Text(LocalDates.short(value)),
      ),
    );
  }
}

/// Vertical gap between form fields.
const formGap = SizedBox(height: 16);
