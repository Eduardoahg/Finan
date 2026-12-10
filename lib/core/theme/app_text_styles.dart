import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

abstract final class AppTextStyles {
  static const String fontFamily = 'Inter';

  /// Tabular figures so every amount and column lines up.
  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  static TextTheme textTheme(FinanColors c) {
    TextStyle s(
      double size,
      FontWeight weight, {
      Color? color,
      double height = 1.3,
      double ls = 0,
    }) => TextStyle(
      fontFamily: fontFamily,
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: ls,
      color: color ?? c.textPrimary,
    );

    return TextTheme(
      displaySmall: s(32, FontWeight.w600, height: 1.15, ls: -0.6),
      headlineMedium: s(26, FontWeight.w600, height: 1.2, ls: -0.4),
      headlineSmall: s(22, FontWeight.w600, height: 1.25, ls: -0.3),
      titleLarge: s(20, FontWeight.w600, ls: -0.2),
      titleMedium: s(16, FontWeight.w600),
      titleSmall: s(14, FontWeight.w600),
      bodyLarge: s(15, FontWeight.w400, height: 1.45),
      bodyMedium: s(14, FontWeight.w400, height: 1.45),
      bodySmall: s(13, FontWeight.w400, color: c.textSecondary, height: 1.4),
      labelLarge: s(14, FontWeight.w500),
      labelMedium: s(13, FontWeight.w500),
      labelSmall: s(12, FontWeight.w500, color: c.textSecondary, ls: 0.2),
    );
  }

  static const TextStyle amountHero = TextStyle(
    fontFamily: fontFamily,
    fontSize: 32,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.6,
    height: 1.15,
    fontFeatures: tabular,
  );

  static const TextStyle amountLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 22,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.3,
    fontFeatures: tabular,
  );

  static const TextStyle amountMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    fontFeatures: tabular,
  );

  static const TextStyle amountSmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    fontFeatures: tabular,
  );
}
