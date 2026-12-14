import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/theme/app_colors.dart';
import 'package:matjary/core/theme/app_radius.dart';
import 'package:matjary/core/theme/app_spacing.dart';
import 'package:matjary/core/theme/app_typography.dart';

/// Light/Dark themes built from the Matjary tokens. [AppColors] is the
/// single source of truth; the [ColorScheme] is derived from it so stock
/// Material widgets pick up the identity automatically.
abstract final class AppTheme {
  static ThemeData light(Locale locale) => _build(
    locale: locale,
    brightness: Brightness.light,
    colors: AppColors.light,
  );

  static ThemeData dark(Locale locale) => _build(
    locale: locale,
    brightness: Brightness.dark,
    colors: AppColors.dark,
  );

  static ThemeData _build({
    required Locale locale,
    required Brightness brightness,
    required AppColors colors,
  }) {
    final textTheme = AppTypography.textTheme(
      locale: locale,
      brightness: brightness,
      colors: colors,
    );

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: colors.primary,
      onPrimary: colors.onPrimary,
      secondary: colors.accent,
      onSecondary: colors.onAccent,
      tertiary: colors.textAccent,
      onTertiary: colors.onPrimary,
      error: colors.error,
      onError: colors.onError,
      surface: colors.surface,
      onSurface: colors.textPrimary,
      onSurfaceVariant: colors.textSecondary,
      surfaceContainerHighest: colors.surfaceMuted,
      outline: colors.outline,
      outlineVariant: colors.surfaceMuted,
    );

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.pill),
    );

    return ThemeData(
      useMaterial3: true,
      // Android-first: the stock zoom transition on every
      // platform, skipped under reduced motion (see builder).
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: _MotionAwarePageTransitionsBuilder(
            ZoomPageTransitionsBuilder(),
          ),
          TargetPlatform.iOS: _MotionAwarePageTransitionsBuilder(
            ZoomPageTransitionsBuilder(),
          ),
          TargetPlatform.macOS: _MotionAwarePageTransitionsBuilder(
            ZoomPageTransitionsBuilder(),
          ),
          TargetPlatform.windows: _MotionAwarePageTransitionsBuilder(
            ZoomPageTransitionsBuilder(),
          ),
          TargetPlatform.linux: _MotionAwarePageTransitionsBuilder(
            ZoomPageTransitionsBuilder(),
          ),
          TargetPlatform.fuchsia: _MotionAwarePageTransitionsBuilder(
            ZoomPageTransitionsBuilder(),
          ),
        },
      ),
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colors.background,
      textTheme: textTheme,
      extensions: [colors],
      appBarTheme: AppBarTheme(
        backgroundColor: colors.background,
        foregroundColor: colors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.headlineMedium,
      ),
      dividerTheme: DividerThemeData(
        color: colors.surfaceMuted,
        thickness: 1,
        space: 1,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          elevation: 0,
          minimumSize: const Size(64, 52),
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpacing.s24,
          ),
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.textAccent,
          minimumSize: const Size(64, 52),
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpacing.s24,
          ),
          side: BorderSide(color: colors.outline),
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colors.textAccent,
          textStyle: textTheme.labelLarge,
        ),
      ),
      inputDecorationTheme: _inputTheme(colors, textTheme),
      cardTheme: CardThemeData(
        color: colors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: colors.surfaceMuted),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colors.surface,
        selectedColor: colors.primary,
        labelStyle: textTheme.labelMedium,
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          color: colors.onPrimary,
        ),
        side: BorderSide(color: colors.surfaceMuted),
        shape: const StadiumBorder(),
        showCheckmark: false,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colors.surface,
        indicatorColor: colors.surfaceMuted,
        elevation: 0,
        labelTextStyle: WidgetStatePropertyAll(textTheme.labelMedium),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? colors.textAccent
                : colors.textSecondary,
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.glass),
        ),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyMedium,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
        ),
      ),
    );
  }

  static InputDecorationTheme _inputTheme(
    AppColors colors,
    TextTheme textTheme,
  ) {
    OutlineInputBorder border(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.input),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return InputDecorationTheme(
      filled: true,
      fillColor: colors.surface,
      constraints: const BoxConstraints(minHeight: 56),
      contentPadding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacing.s16,
        vertical: AppSpacing.s16,
      ),
      hintStyle: textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
      labelStyle: textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
      errorStyle: textTheme.bodySmall?.copyWith(color: colors.error),
      prefixIconColor: colors.textSecondary,
      suffixIconColor: colors.textSecondary,
      border: border(colors.surfaceMuted),
      enabledBorder: border(colors.surfaceMuted),
      disabledBorder: border(colors.surfaceMuted),
      // textAccent, not primary: the focus ring needs 3:1 on the surface.
      focusedBorder: border(colors.textAccent, 2),
      errorBorder: border(colors.error),
      focusedErrorBorder: border(colors.error, 2),
    );
  }
}

/// The platform page transition, skipped entirely when the
/// system asks for reduced motion: route changes land
/// instantly instead of zooming or sliding.
class _MotionAwarePageTransitionsBuilder extends PageTransitionsBuilder {
  const new(this._delegate);

  final PageTransitionsBuilder _delegate;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return _delegate.buildTransitions(
      route,
      context,
      animation,
      secondaryAnimation,
      child,
    );
  }
}
