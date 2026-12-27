import 'package:material_ui/material_ui.dart';

/// Semantic color tokens. Widgets must read colors from here (via
/// `context.finanColors`) instead of hard-coding hex values.
@immutable
class FinanColors extends ThemeExtension<FinanColors> {
  const FinanColors({
    required this.accent,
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
    required this.accents,
  });

  /// Buttons, selection and focus. The user picks it; it never means income.
  final Color accent;

  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color outline;
  final Color textPrimary;
  final Color textSecondary;

  /// Income (forest green), whatever the accent.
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

  /// Accent colors, by token name. Darker (or lighter) than [palette]: they
  /// are also text.
  final Map<String, Color> accents;

  Color get savings => transfer;

  Color token(String name) => palette[name] ?? palette['slate']!;

  /// Same colors with the accent called [name], or these if it is unknown.
  FinanColors withAccent(String name) {
    final color = accents[name];
    return color == null ? this : _with(accent: color);
  }

  static const defaultAccent = 'forest';

  /// Names in the order they are offered: neighbors look alike.
  static const List<String> paletteTokens = [
    'forest',
    'sage',
    'olive',
    'mint',
    'teal',
    'ocean',
    'slate',
    'indigo',
    'lavender',
    'plum',
    'berry',
    'rose',
    'wine',
    'terracotta',
    'orange',
    'amber',
    'mustard',
    'sand',
    'coffee',
    'graphite',
  ];

  /// Accents to pick from. Terracotta and amber stay out: they mean expenses
  /// and alerts.
  static const List<String> accentTokens = [
    'forest',
    'teal',
    'ocean',
    'slate',
    'indigo',
    'plum',
    'berry',
    'graphite',
  ];

  static const light = FinanColors(
    accent: Color(0xFF1E7355),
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
      'sage': Color(0xFF6B8A5E),
      'olive': Color(0xFF6A6E1F),
      'mint': Color(0xFF1F9483),
      'ocean': Color(0xFF1F6FA8),
      'indigo': Color(0xFF4A52A3),
      'lavender': Color(0xFF8468BF),
      'berry': Color(0xFFA8356A),
      'rose': Color(0xFFC06480),
      'wine': Color(0xFF7A2A3C),
      'coffee': Color(0xFF664531),
      'orange': Color(0xFFC9661A),
      'mustard': Color(0xFF8F7A0E),
    },
    accents: {
      'forest': Color(0xFF1E7355),
      'teal': Color(0xFF1F6A70),
      'ocean': Color(0xFF1B6397),
      'slate': Color(0xFF3B587D),
      'indigo': Color(0xFF4A52A3),
      'plum': Color(0xFF74486E),
      'berry': Color(0xFFA02F63),
      'graphite': Color(0xFF4F565D),
    },
  );

  static const dark = FinanColors(
    accent: Color(0xFF63C29C),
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
      'sage': Color(0xFFA9CB9B),
      'olive': Color(0xFFC2C66A),
      'mint': Color(0xFF7FE0CB),
      'ocean': Color(0xFF62B4EA),
      'indigo': Color(0xFF9BA2F0),
      'lavender': Color(0xFFC7B2F5),
      'berry': Color(0xFFF08FBC),
      'rose': Color(0xFFF0BCC8),
      'wine': Color(0xFFD07F90),
      'coffee': Color(0xFFB8957C),
      'orange': Color(0xFFF0904A),
      'mustard': Color(0xFFE3D158),
    },
    accents: {
      'forest': Color(0xFF63C29C),
      'teal': Color(0xFF7CC4C8),
      'ocean': Color(0xFF74BDEB),
      'slate': Color(0xFF93AED0),
      'indigo': Color(0xFFA3A9F2),
      'plum': Color(0xFFD0A6CA),
      'berry': Color(0xFFF096C0),
      'graphite': Color(0xFFB4BABF),
    },
  );

  FinanColors _with({required Color accent}) => FinanColors(
    accent: accent,
    background: background,
    surface: surface,
    surfaceMuted: surfaceMuted,
    outline: outline,
    textPrimary: textPrimary,
    textSecondary: textSecondary,
    income: income,
    expense: expense,
    transfer: transfer,
    warning: warning,
    error: error,
    palette: palette,
    accents: accents,
  );

  @override
  FinanColors copyWith() => this;

  @override
  FinanColors lerp(FinanColors? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return FinanColors(
      accent: l(accent, other.accent),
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
      accents: t < 0.5 ? accents : other.accents,
    );
  }
}

extension FinanColorsContext on BuildContext {
  FinanColors get finanColors => Theme.of(this).extension<FinanColors>()!;
}
