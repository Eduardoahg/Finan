import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/l10n.dart';

/// Amber warning of an interest-only loan whose last payments paid no
/// capital. Icon and text carry the meaning, not the color.
class InterestOnlyNotice extends StatelessWidget {
  const InterestOnlyNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: Insets.md),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(Insets.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.trending_flat, color: context.finanColors.warning),
              const SizedBox(width: Insets.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.loanInterestOnlyStuckTitle, style: text.titleSmall),
                    const SizedBox(height: Insets.xs),
                    Text(l10n.loanInterestOnlyStuckBody, style: text.bodyMedium),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
