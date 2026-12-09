import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/theme/app_colors.dart';

double _luminance(Color color) {
  double channel(double value) {
    return value <= 0.03928
        ? value / 12.92
        : math.pow((value + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * channel(color.r) +
      0.7152 * channel(color.g) +
      0.0722 * channel(color.b);
}

double _contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  for (final (name, colors) in [
    ('light', AppColors.light),
    ('dark', AppColors.dark),
  ]) {
    group('AppColors.$name contrast', () {
      test('text pairs reach 4.5:1', () {
        final pairs = <(Color, Color)>[
          (colors.textPrimary, colors.background),
          (colors.textPrimary, colors.surface),
          (colors.textSecondary, colors.background),
          (colors.textSecondary, colors.surface),
          (colors.textAccent, colors.surface),
          (colors.accentText, colors.surface),
          (colors.onPrimary, colors.primary),
          (colors.onAccent, colors.accent),
          (colors.onError, colors.error),
          (colors.error, colors.surface),
        ];
        for (final (foreground, background) in pairs) {
          expect(_contrast(foreground, background), greaterThanOrEqualTo(4.5));
        }
      });

      test('interactive elements reach 3:1', () {
        expect(
          _contrast(colors.primary, colors.background),
          greaterThanOrEqualTo(3),
        );
        expect(
          _contrast(colors.outline, colors.background),
          greaterThanOrEqualTo(3),
        );
      });
    });
  }
}
