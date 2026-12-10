import '../../../core/money/money_formatter.dart';
import 'notice_builder.dart';

/// What the repository needs to render notices; resolved per sync so a
/// privacy-mode change is picked up on the next one.
class NoticeEnvironment {
  const NoticeEnvironment({
    required this.privacyMode,
    required this.texts,
    this.formatter = const MoneyFormatter(),
  });

  final bool privacyMode;
  final NoticeTexts texts;
  final MoneyFormatter formatter;
}
