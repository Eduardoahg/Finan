import 'package:material_ui/material_ui.dart';

import '../theme/app_text_styles.dart';
import '../theme/motion.dart';
import 'amount_text.dart';

/// Amount that counts from its last value to the new one when it changes.
/// The first value shows as it is: opening a page never shows a false one.
class CountingAmount extends StatefulWidget {
  const CountingAmount(
    this.minor,
    this.currencyCode, {
    super.key,
    this.tone = AmountTone.neutral,
    this.style = AppTextStyles.amountMedium,
    this.textAlign = TextAlign.end,
  });

  final int minor;
  final String currencyCode;
  final AmountTone tone;
  final TextStyle style;
  final TextAlign textAlign;

  static const _steps = 1000;

  /// Amount at [step] of [_steps] between two amounts, in integers.
  static int between(int from, int to, int step) =>
      from +
      ((BigInt.from(to) - BigInt.from(from)) * BigInt.from(step) ~/ BigInt.from(_steps)).toInt();

  @override
  State<CountingAmount> createState() => _CountingAmountState();
}

class _CountingAmountState extends State<CountingAmount> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: Motion.slow, value: 1);
  late int _from = widget.minor;

  int get _shown => CountingAmount.between(
    _from,
    widget.minor,
    (Motion.curve.transform(_controller.value) * CountingAmount._steps).round(),
  );

  @override
  void didUpdateWidget(CountingAmount old) {
    super.didUpdateWidget(old);
    if (old.minor == widget.minor && old.currencyCode == widget.currencyCode) return;
    if (old.currencyCode != widget.currencyCode || Motion.isOff(context)) {
      _from = widget.minor;
      _controller.value = 1;
      return;
    }
    _from = CountingAmount.between(
      _from,
      old.minor,
      (Motion.curve.transform(_controller.value) * CountingAmount._steps).round(),
    );
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) => ExcludeSemantics(
      // Figures halfway are not read out.
      excluding: _controller.isAnimating,
      child: AmountText(
        _shown,
        widget.currencyCode,
        tone: widget.tone,
        style: widget.style,
        textAlign: widget.textAlign,
      ),
    ),
  );
}
