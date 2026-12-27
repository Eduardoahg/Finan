import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/l10n.dart';

/// Says, before saving, that a payment that clears the loan is refused while
/// there are overdue installments. Icon and text carry the meaning.
class OverdueFirstNotice extends StatelessWidget {
  const OverdueFirstNotice({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Insets.sm),
    child: Row(
      children: [
        Icon(Icons.warning_amber_outlined, size: 18, color: context.finanColors.warning),
        const SizedBox(width: Insets.sm),
        Expanded(child: Text(context.l10n.loanPayOverdueFirst)),
      ],
    ),
  );
}
