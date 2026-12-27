import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/growing.dart';

typedef BarItem = ({String label, int valueMinor, String? caption});

/// Ranked magnitudes as thin single-hue bars with direct labels and values.
/// Identity comes from the text label, never from color.
class HorizontalBars extends StatelessWidget {
  const HorizontalBars({
    super.key,
    required this.items,
    required this.currencyCode,
    required this.color,
  });

  final List<BarItem> items;
  final String currencyCode;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = context.finanColors;
    final text = Theme.of(context).textTheme;
    final total = items.fold<int>(0, (sum, i) => sum + i.valueMinor);
    final max = items.fold<int>(0, (m, i) => i.valueMinor > m ? i.valueMinor : m);

    return Column(
      children: [
        for (final item in items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Insets.sm),
            child: Semantics(
              label: '${item.label}: ${total == 0 ? 0 : item.valueMinor * 100 ~/ total}%',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.label,
                          style: text.bodyMedium,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        total == 0 ? '' : '${(item.valueMinor * 1000 ~/ total + 5) ~/ 10}%  ',
                        style: text.bodySmall,
                      ),
                      AmountText(item.valueMinor, currencyCode),
                    ],
                  ),
                  const SizedBox(height: Insets.xs),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final fraction = max == 0 ? 0.0 : item.valueMinor / max;
                      return Stack(
                        children: [
                          Container(
                            height: 8,
                            decoration: BoxDecoration(
                              color: colors.surfaceMuted,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          Growing(
                            value: fraction,
                            builder: (context, value) => Container(
                              height: 8,
                              width: (constraints.maxWidth * value).clamp(4, constraints.maxWidth),
                              decoration: BoxDecoration(
                                color: color,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  if (item.caption != null) ...[
                    const SizedBox(height: Insets.xs),
                    Text(item.caption!, style: text.bodySmall),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}
