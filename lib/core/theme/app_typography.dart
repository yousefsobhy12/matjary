import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/theme/app_colors.dart';

/// Builds the app [TextTheme]. The font family follows the locale:
/// Outfit for Latin, Readex Pro for Arabic (the proven Evolo pairing).
abstract final class AppTypography {
  static const _latinFamily = 'Outfit';
  static const _arabicFamily = 'ReadexPro';

  static TextTheme textTheme({
    required Locale locale,
    required Brightness brightness,
    required AppColors colors,
  }) {
    final isArabic = locale.languageCode == 'ar';
    final family = isArabic ? _arabicFamily : _latinFamily;
    // Outfit has no Arabic glyphs, so each family falls back to the other.
    final fallback = [if (isArabic) _latinFamily else _arabicFamily];
    // Arabic glyphs need more vertical room than Latin.
    final height = isArabic ? 1.5 : 1.3;

    TextStyle style(double size, FontWeight weight, {Color? color}) {
      return TextStyle(
        fontFamily: family,
        fontFamilyFallback: fallback,
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: 0, // never track Arabic text
        color: color ?? colors.textPrimary,
      );
    }

    // Start from Flutter's defaults so unused slots still get our
    // font/color, then override the slots we use.
    final base = ThemeData(brightness: brightness).textTheme.apply(
      fontFamily: family,
      fontFamilyFallback: fallback,
      displayColor: colors.textPrimary,
      bodyColor: colors.textPrimary,
    );

    return base.merge(
      TextTheme(
        headlineLarge: style(32, FontWeight.w600),
        headlineMedium: style(24, FontWeight.w600),
        titleLarge: style(20, FontWeight.w600),
        titleMedium: style(17, FontWeight.w500),
        bodyLarge: style(16, FontWeight.w400),
        bodyMedium: style(15, FontWeight.w400),
        bodySmall: style(13, FontWeight.w400, color: colors.textSecondary),
        labelLarge: style(16, FontWeight.w600),
        labelMedium: style(13, FontWeight.w500),
      ),
    );
  }
}
