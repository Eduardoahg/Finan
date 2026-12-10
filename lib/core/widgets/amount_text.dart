import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../money/currency.dart';
import '../money/money_formatter.dart';
import '../privacy/privacy_mode.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Semantic tone of an amount. Color is never the only signal: income and
/// expense also carry a sign.
enum AmountTone { neutral, income, expense, transfer, signed }

/// Renders money from integer minor units. All amounts in the UI must use
/// this widget so privacy mode and tabular figures apply everywhere.
class AmountText extends ConsumerWidget {
  const AmountText(
    this.minor,
    this.currencyCode, {
    super.key,
    this.tone = AmountTone.neutral,
    this.style = AppTextStyles.amountMedium,
    this.textAlign = TextAlign.end,
    this.color,
  });

  final int minor;
  final String currencyCode;
  final AmountTone tone;
  final TextStyle style;
  final TextAlign textAlign;
  final Color? color;

  static const _formatter = MoneyFormatter();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hidden = ref.watch(privacyModeProvider);
    final colors = context.finanColors;
    final currency = Currency.tryParse(currencyCode);

    final (SignDisplay sign, int value, Color tint) = switch (tone) {
      AmountTone.neutral => (
        SignDisplay.auto,
        minor,
        minor < 0 ? colors.expense : colors.textPrimary,
      ),
      AmountTone.income => (SignDisplay.always, minor.abs(), colors.income),
      AmountTone.expense => (SignDisplay.always, -minor.abs(), colors.expense),
      AmountTone.transfer => (SignDisplay.never, minor, colors.transfer),
      AmountTone.signed => (
        SignDisplay.always,
        minor,
        minor > 0 ? colors.income : (minor < 0 ? colors.expense : colors.textPrimary),
      ),
    };

    final String text;
    if (currency == null) {
      text = '—';
    } else if (hidden) {
      text = '${currency.symbol}\u00A0••••';
    } else {
      text = _formatter.formatMinor(value, currency, sign: sign);
    }

    return Text(
      text,
      style: style.copyWith(color: color ?? tint),
      textAlign: textAlign,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      semanticsLabel: hidden ? context.l10n.amountHidden : null,
    );
  }
}
