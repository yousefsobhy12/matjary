import 'package:material_ui/material_ui.dart';

/// Matjary color tokens (S2 identity).
///
/// An indigo primary with a warm amber accent for offers and discounts,
/// on a blue-grey background in Light and a deep navy in Dark.
/// Yousef chose indigo (2026-12-09) after trying blue and the first
/// teal/green version. The
/// green values are recorded in the project tracking file.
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

  /// Blue dark/light enough to read as text (prices, links, focus rings).
  final Color textAccent;
  final Color error;
  final Color onError;
  final Color outline;

  static const light = AppColors(
    background: Color(0xFFF2F5FA),
    // Barely off-white, not stark white: pure white cards and
    // sheets felt harsh in light mode.
    surface: Color(0xFFF7F9FC),
    surfaceMuted: Color(0xFFE2EAF4),
    primary: Color(0xFF5B4BD6), // indigo, white on it: 6.14:1
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFFF2A93B),
    onAccent: Color(0xFF3A2703), // 7.15:1 on accent
    accentText: Color(0xFF9A6206), // 5.09:1 on surface
    textPrimary: Color(0xFF101E33),
    textSecondary: Color(0xFF44566E), // 6.86:1 on background
    textAccent: Color(0xFF4636B8), // darker indigo for text on surface
    error: Color(0xFFB3261E),
    onError: Color(0xFFFFFFFF),
    outline: Color(0xFF5F738C), // 4.45:1 on background
  );

  static const dark = AppColors(
    // Deep navy, not pure black: the dark mode is dark blue by request.
    background: Color(0xFF0A1628),
    surface: Color(0xFF12233C),
    surfaceMuted: Color(0xFF1B3050),
    // Lightened so it stays vivid and readable on the navy background.
    primary: Color(0xFF9D8FF5), // lightened indigo on the navy background
    onPrimary: Color(0xFF17103A), // on lightened indigo primary
    accent: Color(0xFFF5B74D),
    onAccent: Color(0xFF33230A), // 8.49:1 on accent
    accentText: Color(0xFFF5B74D), // 8.84:1 on surface
    textPrimary: Color(0xFFEAF1FB),
    textSecondary: Color(0xFFA9BCD4), // 9.35:1 on background
    textAccent: Color(0xFFB7ABFA), // light indigo for text on dark surface
    error: Color(0xFFFF8A80),
    onError: Color(0xFF2A0E0B),
    outline: Color(0xFF7C93B0), // 5.75:1 on background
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
