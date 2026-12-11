import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/l10n.dart';

/// Layout of a payment sheet: title, scrollable fields, cancel / save.
class LoanSheetFrame extends StatelessWidget {
  const LoanSheetFrame({
    super.key,
    required this.title,
    this.subtitle,
    required this.children,
    required this.saveLabel,
    required this.onSave,
    this.saving = false,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;
  final String saveLabel;
  final VoidCallback onSave;
  final bool saving;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        Insets.lg,
        Insets.md,
        Insets.lg,
        Insets.lg + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: text.titleLarge),
          if (subtitle != null) ...[
            const SizedBox(height: Insets.xs),
            Text(subtitle!, style: text.bodyMedium),
          ],
          const SizedBox(height: Insets.lg),
          ...children,
          const SizedBox(height: Insets.lg),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: Insets.sm,
            children: [
              TextButton(
                onPressed: saving ? null : () => Navigator.pop(context),
                child: Text(l10n.loanDialogCancel),
              ),
              FilledButton(onPressed: saving ? null : onSave, child: Text(saveLabel)),
            ],
          ),
        ],
      ),
    );
  }
}
