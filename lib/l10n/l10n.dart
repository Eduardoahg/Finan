import 'package:material_ui/material_ui.dart';

import 'app_localizations.dart';

export 'app_localizations.dart';

extension L10nContext on BuildContext {
  /// UI strings for the current locale (generated from `lib/l10n/*.arb`).
  AppLocalizations get l10n => AppLocalizations.of(this);
}
