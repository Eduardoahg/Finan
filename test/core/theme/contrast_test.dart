import 'dart:math' as math;

import 'package:finan_app/core/theme/app_colors.dart';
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
      for (final token in FinanColors.paletteTokens) {
        test('palette $token on surface >= 3:1 (icons)', () {
          expect(_contrast(c.token(token), c.surface), greaterThanOrEqualTo(3.0));
        });
      }
    });
  }
}
