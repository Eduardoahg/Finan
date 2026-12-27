import 'dart:math' as math;

import 'package:finan_app/core/theme/app_colors.dart';
import 'package:finan_app/core/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  for (final (name, c) in [('light', FinanColors.light), ('dark', FinanColors.dark)]) {
    group('WCAG AA contrast ($name)', () {
      final textColors = {
        'textPrimary': c.textPrimary,
        'textSecondary': c.textSecondary,
        'income': c.income,
        'expense': c.expense,
        'transfer': c.transfer,
        'warning': c.warning,
        'error': c.error,
      };
      for (final bg in {'background': c.background, 'surface': c.surface}.entries) {
        for (final fg in textColors.entries) {
          test('${fg.key} on ${bg.key} >= 4.5:1', () {
            expect(_contrast(fg.value, bg.value), greaterThanOrEqualTo(4.5));
          });
        }
      }
      test('every offered name has its color, and only those', () {
        expect(c.palette.keys, unorderedEquals(FinanColors.paletteTokens));
        expect(c.accents.keys, unorderedEquals(FinanColors.accentTokens));
        expect(c.accents[FinanColors.defaultAccent], c.accent);
      });
      for (final accent in FinanColors.accentTokens) {
        test('accent $accent works as text and as a button', () {
          final theme = name == 'light'
              ? AppTheme.light(accent: accent)
              : AppTheme.dark(accent: accent);
          final themed = theme.extension<FinanColors>()!;
          expect(themed.accent, c.accents[accent]);
          expect(_contrast(themed.accent, c.background), greaterThanOrEqualTo(4.5));
          expect(_contrast(themed.accent, c.surface), greaterThanOrEqualTo(4.5));
          final scheme = theme.colorScheme;
          expect(scheme.primary, themed.accent);
          expect(_contrast(scheme.onPrimary, scheme.primary), greaterThanOrEqualTo(4.5));
          final snackBar = theme.snackBarTheme;
          expect(
            _contrast(snackBar.actionTextColor!, snackBar.backgroundColor!),
            greaterThanOrEqualTo(4.5),
          );
          // The accent never changes what a color means.
          expect((themed.income, themed.expense), (c.income, c.expense));
        });
      }
      test('an unknown accent shows as the original', () {
        expect(c.withAccent('neon').accent, c.accent);
      });
      for (final token in FinanColors.paletteTokens) {
        test('palette $token on surface >= 3:1 (icons)', () {
          expect(_contrast(c.token(token), c.surface), greaterThanOrEqualTo(3.0));
        });
      }
    });
  }
}
