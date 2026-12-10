import 'package:material_ui/material_ui.dart';

import '../../accounts/domain/account.dart';

/// Account dropdown; [accounts] is already filtered by the form.
class RecurringAccountField extends StatelessWidget {
  const RecurringAccountField({
    super.key,
    required this.label,
    required this.accounts,
    required this.value,
    required this.onChanged,
    this.errorText,
  });

  final String label;
  final List<Account> accounts;
  final String? value;
  final ValueChanged<String?> onChanged;
  final String? errorText;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
    // Re-seeds when the option list changes (initialValue is read once).
    key: ValueKey('$label-${accounts.map((a) => a.id).join(',')}'),
    initialValue: accounts.any((a) => a.id == value) ? value : null,
    isExpanded: true,
    decoration: InputDecoration(labelText: label, errorText: errorText),
    items: [
      for (final a in accounts)
        DropdownMenuItem(
          value: a.id,
          child: Text('${a.name} · ${a.currencyCode}', overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: onChanged,
  );
}
