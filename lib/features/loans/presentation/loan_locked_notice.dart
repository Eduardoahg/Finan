import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/l10n.dart';

/// Banner of the edit form when the financial terms are locked by payments.
class LoanLockedNotice extends StatelessWidget {
  const LoanLockedNotice({super.key});

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(Insets.md),
      child: Row(
        children: [
          const Icon(Icons.lock_outline),
          const SizedBox(width: Insets.md),
          Expanded(child: Text(context.l10n.loanFormLocked)),
        ],
      ),
    ),
  );
}
