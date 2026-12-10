import 'package:material_ui/material_ui.dart';

/// Semantic color tokens. Widgets must read colors from here (via
/// `context.finanColors`) instead of hard-coding hex values.
@immutable
class FinanColors extends ThemeExtension<FinanColors> {
  const FinanColors({
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.outline,
    required this.textPrimary,
    required this.textSecondary,
    required this.income,
    required this.expense,
    required this.transfer,
    required this.warning,
    required this.error,
    required this.palette,
  });

  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color outline;
  final Color textPrimary;
  final Color textSecondary;

  /// Income and primary accent (forest green).
  final Color income;

  /// Expenses (terracotta).
  final Color expense;

  /// Savings and transfers (slate blue).
  final Color transfer;

  /// Alerts and loans (warm amber).
  final Color warning;

  /// Validation errors (distinct from expense).
  final Color error;

  /// Calm categorical colors for accounts and categories, by token name.
  final Map<String, Color> palette;

  Color get savings => transfer;

  Color token(String name) => palette[name] ?? palette['slate']!;

  static const List<String> paletteTokens = [
    'forest',
    'terracotta',
    'slate',
    'amber',
    'teal',
    'plum',
    'sand',
    'graphite',
  ];

  static const light = FinanColors(
    background: Color(0xFFF6F4EF),
    surface: Color(0xFFFCFBF8),
    surfaceMuted: Color(0xFFEEEAE2),
    outline: Color(0xFFD8D2C7),
    textPrimary: Color(0xFF1E2421),
    textSecondary: Color(0xFF59605B),
    income: Color(0xFF1E7355),
    expense: Color(0xFFB0503A),
    transfer: Color(0xFF3B587D),
    warning: Color(0xFF94600F),
    error: Color(0xFFA8322A),
    palette: {
      'forest': Color(0xFF2F7A5C),
      'terracotta': Color(0xFFB4583F),
      'slate': Color(0xFF44607F),
      'amber': Color(0xFF9A6514),
      'teal': Color(0xFF2C7378),
      'plum': Color(0xFF7A5675),
      'sand': Color(0xFF8A7350),
      'graphite': Color(0xFF5A6168),
    },
  );

  static const dark = FinanColors(
    background: Color(0xFF15191C),
    surface: Color(0xFF1C2125),
    surfaceMuted: Color(0xFF252B30),
    outline: Color(0xFF363E44),
    textPrimary: Color(0xFFE9E6E0),
    textSecondary: Color(0xFFA4AAA6),
    income: Color(0xFF63C29C),
    expense: Color(0xFFE9967F),
    transfer: Color(0xFF93AED0),
    warning: Color(0xFFE5B562),
    error: Color(0xFFF0A39B),
    palette: {
      'forest': Color(0xFF6CC3A0),
      'terracotta': Color(0xFFE9967F),
      'slate': Color(0xFF93AED0),
      'amber': Color(0xFFE5B562),
      'teal': Color(0xFF7CC4C8),
      'plum': Color(0xFFC9A3C3),
      'sand': Color(0xFFCDB892),
      'graphite': Color(0xFFAEB4BA),
    },
  );

  @override
  FinanColors copyWith() => this;

  @override
  FinanColors lerp(FinanColors? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return FinanColors(
      background: l(background, other.background),
      surface: l(surface, other.surface),
      surfaceMuted: l(surfaceMuted, other.surfaceMuted),
      outline: l(outline, other.outline),
      textPrimary: l(textPrimary, other.textPrimary),
      textSecondary: l(textSecondary, other.textSecondary),
      income: l(income, other.income),
      expense: l(expense, other.expense),
      transfer: l(transfer, other.transfer),
      warning: l(warning, other.warning),
      error: l(error, other.error),
      palette: {
        for (final key in palette.keys) key: l(palette[key]!, other.palette[key] ?? palette[key]!),
      },
    );
  }
}

extension FinanColorsContext on BuildContext {
  FinanColors get finanColors => Theme.of(this).extension<FinanColors>()!;
}
