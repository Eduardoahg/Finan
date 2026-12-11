import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../l10n/l10n.dart';
import '../providers.dart';

/// "Faltan RD$ X para respaldar tus metas" when the account holds less than
/// the progress of its non-archived goals. Warns, never blocks. Nothing
/// otherwise.
class GoalBackingNotice extends ConsumerWidget {
  const GoalBackingNotice({
    super.key,
    required this.accountId,
    required this.currencyCode,
    this.padding = EdgeInsets.zero,
  });

  final String accountId;
  final String currencyCode;

  /// Space around the notice, only when it shows.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unassigned = ref.watch(unassignedByAccountProvider).value?[accountId];
    if (unassigned == null || unassigned >= 0) return const SizedBox.shrink();
    final l10n = context.l10n;
    final colors = context.finanColors;
    final text = Theme.of(context).textTheme;
    final card = Card(
      child: Padding(
        padding: const EdgeInsets.all(Insets.md),
        child: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: colors.warning),
            const SizedBox(width: Insets.sm),
            Expanded(
              child: Wrap(
                spacing: Insets.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(l10n.goalBackingBefore, style: text.bodyMedium),
                  AmountText(
                    -unassigned,
                    currencyCode,
                    style: AppTextStyles.amountSmall,
                    textAlign: TextAlign.start,
                  ),
                  Text(l10n.goalBackingAfter, style: text.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    return Padding(padding: padding, child: card);
  }
}
