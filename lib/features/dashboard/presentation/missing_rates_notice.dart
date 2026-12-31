import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/l10n.dart';

/// Says which currencies are left out of the net worth, and opens the rates.
class MissingRatesNotice extends StatelessWidget {
  const MissingRatesNotice({super.key, required this.currencies});

  final Iterable<String> currencies;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(Radii.sm),
    onTap: () => context.push(Routes.exchangeRates),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: Insets.xs),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, size: 18, color: context.finanColors.warning),
          const SizedBox(width: Insets.sm),
          Expanded(
            child: Text(
              context.l10n.dashboardMissingRates(currencies.join(', ')),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    ),
  );
}
