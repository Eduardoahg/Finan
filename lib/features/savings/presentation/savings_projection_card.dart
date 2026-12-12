import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/decimal_parser.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../l10n/l10n.dart';
import '../../accounts/domain/account.dart';
import '../providers.dart';

/// Balance projection at 3, 6, 12 and 24 months plus a free horizon, with
/// an optional monthly contribution. Neither field is saved.
class SavingsProjectionCard extends ConsumerStatefulWidget {
  const SavingsProjectionCard({super.key, required this.account});

  final Account account;

  @override
  ConsumerState<SavingsProjectionCard> createState() => _SavingsProjectionCardState();
}

class _SavingsProjectionCardState extends ConsumerState<SavingsProjectionCard> {
  final _contribution = TextEditingController();
  final _months = TextEditingController();
  int _contributionMinor = 0;
  String? _contributionError;
  int? _customMonths;
  bool _monthsInvalid = false;

  @override
  void dispose() {
    _contribution.dispose();
    _months.dispose();
    super.dispose();
  }

  void _onContribution(String value) {
    if (value.trim().isEmpty) {
      setState(() {
        _contributionMinor = 0;
        _contributionError = null;
      });
      return;
    }
    final parsed = MoneyParser.parse(value, widget.account.currency);
    setState(() {
      _contributionMinor = parsed.value ?? 0;
      _contributionError = parsed.message;
    });
  }

  void _onMonths(String value) {
    final text = value.trim();
    final months = int.tryParse(text);
    final valid = months != null && months >= 1 && months <= kMaxProjectionMonths;
    setState(() {
      _customMonths = valid ? months : null;
      _monthsInvalid = text.isNotEmpty && !valid;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.finanColors;
    final text = Theme.of(context).textTheme;
    final code = widget.account.currencyCode;
    final rows = [
      ...ref.watch(savingsProjectionProvider(widget.account.id, _contributionMinor, _customMonths)),
    ]..sort((a, b) => a.months.compareTo(b.months));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Insets.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.trending_up, color: colors.savings),
                const SizedBox(width: Insets.sm),
                Expanded(child: Text(l10n.savingsProjectionTitle, style: text.titleMedium)),
              ],
            ),
            const SizedBox(height: Insets.xs),
            Text(l10n.savingsProjectionHint, style: text.bodySmall),
            formGap,
            Wrap(
              spacing: Insets.md,
              runSpacing: Insets.md,
              children: [
                SizedBox(
                  width: 240,
                  child: AmountField(
                    controller: _contribution,
                    currency: widget.account.currency,
                    label: l10n.savingsProjectionContribution,
                    errorText: _contributionError,
                    onChanged: _onContribution,
                  ),
                ),
                SizedBox(
                  width: 200,
                  child: TextField(
                    controller: _months,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(4),
                    ],
                    onChanged: _onMonths,
                    decoration: InputDecoration(
                      labelText: l10n.savingsProjectionCustom,
                      errorText: _monthsInvalid
                          ? l10n.savingsProjectionCustomError(kMaxProjectionMonths)
                          : null,
                      errorMaxLines: 2,
                    ),
                  ),
                ),
              ],
            ),
            formGap,
            _Row(
              months: const SizedBox.shrink(),
              balance: Text(
                l10n.savingsProjectionBalance,
                style: text.labelSmall,
                textAlign: TextAlign.end,
              ),
              interest: Text(
                l10n.savingsProjectionInterest,
                style: text.labelSmall,
                textAlign: TextAlign.end,
              ),
            ),
            for (final r in rows)
              _Row(
                key: ValueKey('savings-projection-${r.months}'),
                months: Text(l10n.savingsProjectionMonths(r.months)),
                balance: r.outOfRange
                    ? _outOfRange(context)
                    : AmountText(r.balanceMinor, code, style: AppTextStyles.amountSmall),
                interest: r.outOfRange
                    ? _outOfRange(context)
                    : AmountText(
                        r.interestNetMinor,
                        code,
                        tone: AmountTone.income,
                        style: AppTextStyles.amountSmall,
                      ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Shown instead of an amount past `kMaxAbsMinor`.
Widget _outOfRange(BuildContext context) => Text(
  context.l10n.savingsProjectionOutOfRange,
  style: Theme.of(context).textTheme.bodySmall,
  textAlign: TextAlign.end,
);

class _Row extends StatelessWidget {
  const _Row({super.key, required this.months, required this.balance, required this.interest});

  final Widget months;
  final Widget balance;
  final Widget interest;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: Insets.xs),
    child: Row(
      children: [
        Expanded(flex: 2, child: months),
        Expanded(flex: 3, child: balance),
        const SizedBox(width: Insets.md),
        Expanded(flex: 3, child: interest),
      ],
    ),
  );
}
