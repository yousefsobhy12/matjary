import 'package:material_ui/material_ui.dart';

/// Matjary color tokens (S2 identity).
///
/// A deep teal primary with a warm amber accent for offers and discounts,
/// on a calm green-grey background. Deliberately unlike Evolo's orange and
/// cream, so the two portfolio apps read as different products.
///
/// Every text pair reaches 4.5:1 and every interactive element 3:1 in both
/// themes; the ratios are locked by `test/core/theme/app_colors_test.dart`.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const new({
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.primary,
    required this.onPrimary,
    required this.accent,
    required this.onAccent,
    required this.accentText,
    required this.textPrimary,
    required this.textSecondary,
    required this.textAccent,
    required this.error,
    required this.onError,
    required this.outline,
  });

  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color primary;
  final Color onPrimary;

  /// Warm amber for offer/discount surfaces. Never body text on its own:
  /// pair it with [onAccent], or use [accentText] for amber text.
  final Color accent;
  final Color onAccent;
  final Color accentText;
  final Color textPrimary;
  final Color textSecondary;

  /// Teal dark/light enough to read as text (prices, links, focus rings).
  final Color textAccent;
  final Color error;
  final Color onError;
  final Color outline;

  static const light = AppColors(
    background: Color(0xFFF4F7F5),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFE7EEEA),
    primary: Color(0xFF0E7C66), // white on it: 5.13:1
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFFF2A93B),
    onAccent: Color(0xFF3A2703), // 7.15:1 on accent
    accentText: Color(0xFF9A6206), // 5.09:1 on surface
    textPrimary: Color(0xFF14201C),
    textSecondary: Color(0xFF4C5B55), // 6.63:1 on background
    textAccent: Color(0xFF0B6553), // 7.00:1 on surface
    error: Color(0xFFB3261E),
    onError: Color(0xFFFFFFFF),
    outline: Color(0xFF6B7A73), // 4.18:1 on background
  );

  static const dark = AppColors(
    // A real dark green-grey, not pure black.
    background: Color(0xFF0F1714),
    surface: Color(0xFF18221E),
    surfaceMuted: Color(0xFF22302A),
    // Lightened so it stays vivid and readable on the dark background.
    primary: Color(0xFF2FBF9B), // 7.85:1 on background
    onPrimary: Color(0xFF06231B), // 7.16:1 on primary
    accent: Color(0xFFF5B74D),
    onAccent: Color(0xFF33230A), // 8.49:1 on accent
    accentText: Color(0xFFF5B74D), // 9.14:1 on surface
    textPrimary: Color(0xFFEEF5F1),
    textSecondary: Color(0xFFA9BBB2), // 9.05:1 on background
    textAccent: Color(0xFF4FD1B0), // 8.61:1 on surface
    error: Color(0xFFFF8A80),
    onError: Color(0xFF2A0E0B),
    outline: Color(0xFF7E9187), // 5.45:1 on background
  );

  @override
  AppColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceMuted,
    Color? primary,
    Color? onPrimary,
    Color? accent,
    Color? onAccent,
    Color? accentText,
    Color? textPrimary,
    Color? textSecondary,
    Color? textAccent,
    Color? error,
    Color? onError,
    Color? outline,
  }) {
    return AppColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      accentText: accentText ?? this.accentText,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textAccent: textAccent ?? this.textAccent,
      error: error ?? this.error,
      onError: onError ?? this.onError,
      outline: outline ?? this.outline,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      accentText: Color.lerp(accentText, other.accentText, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textAccent: Color.lerp(textAccent, other.textAccent, t)!,
      error: Color.lerp(error, other.error, t)!,
      onError: Color.lerp(onError, other.onError, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
    );
  }
}

/// `context.colors` shorthand, as in Evolo.
extension AppColorsX on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}
