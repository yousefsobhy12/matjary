import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/router/app_routes.dart';
import 'package:matjary/core/theme/app_colors.dart';
import 'package:matjary/core/theme/app_radius.dart';
import 'package:matjary/core/theme/app_spacing.dart';

/// The shared frame of the auth screens: an indigo header carrying
/// the brand identity, title and subtitle, with the form in a card
/// overlapping the header's curved bottom edge. Auth screens live
/// outside the shell, so there is no bottom nav. [footer] sits below
/// the card (the sign-in/sign-up switch links).
class AuthScaffold extends StatelessWidget {
  const new({
    super.key,
    required this.title,
    required this.subtitle,
    required this.form,
    this.footer = const [],
  });

  final String title;
  final String subtitle;
  final List<Widget> form;
  final List<Widget> footer;

  // Brand indigo shades for the header in both themes: the dark
  // theme's primary is lightened for text on navy, so white header
  // text needs the deeper brand tones instead.
  static const _headerStart = Color(0xFF5B4BD6);
  static const _headerEnd = Color(0xFF43339F);
  static const _headerSubtitle = Color(0xFFD9D4FF);

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    // Auth screens can be reached by a route guard redirect with
    // nothing under them in the stack; back must return into the
    // app (home) instead of exiting it.
    void goBack() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.home);
      }
    }

    return PopScope(
      canPop: context.canPop(),
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) context.go(AppRoutes.home);
      },
      child: Scaffold(
        backgroundColor: colors.background,
        body: ListView(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          children: [
            _header(context, textTheme, colors, isArabic, goBack),
            Transform.translate(
              offset: const Offset(0, -36),
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpacing.screen,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsetsDirectional.all(
                            AppSpacing.s20,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius: BorderRadius.circular(
                              AppRadius.glass,
                            ),
                            border: Border.all(color: colors.surfaceMuted),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.08),
                                blurRadius: 24,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: form,
                          ),
                        ),
                        if (footer.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.s20),
                          ...footer,
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(
    BuildContext context,
    TextTheme textTheme,
    AppColors colors,
    bool isArabic,
    VoidCallback goBack,
  ) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [_headerStart, _headerEnd],
        ),
        borderRadius: BorderRadiusDirectional.vertical(
          bottom: Radius.circular(36),
        ),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadiusDirectional.vertical(
          bottom: Radius.circular(36),
        ),
        child: Stack(
          children: [
            // A quiet amber glow in the corner; decoration only.
            PositionedDirectional(
              top: -56,
              end: -36,
              child: ExcludeSemantics(
                child: Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.accent.withValues(alpha: 0.22),
                  ),
                ),
              ),
            ),
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpacing.screen,
                  AppSpacing.s8,
                  AppSpacing.screen,
                  // Extra room at the bottom: the form card overlaps
                  // this space.
                  AppSpacing.s32 + AppSpacing.s32,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: IconButton(
                            onPressed: goBack,
                            tooltip: MaterialLocalizations.of(context)
                                .backButtonTooltip,
                            icon: const Icon(Icons.arrow_back_rounded),
                            color: Colors.white,
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.white.withValues(
                                alpha: 0.16,
                              ),
                              minimumSize: const Size(48, 48),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.s16),
                        Row(
                          children: [
                            // Temporary logo placeholder: an amber tile
                            // with the Arabic initial, swapped for the
                            // real app logo when it exists.
                            ExcludeSemantics(
                              child: Container(
                                width: 40,
                                height: 40,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: colors.accent,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  'م',
                                  style: textTheme.titleLarge?.copyWith(
                                    color: _headerEnd,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.s12),
                            Text(
                              isArabic ? 'متجري' : 'Matjary',
                              style: textTheme.titleLarge?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.s24),
                        Text(
                          title,
                          style: textTheme.headlineMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.s8),
                        Text(
                          subtitle,
                          style: textTheme.bodyMedium?.copyWith(
                            color: _headerSubtitle,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shared filled-field decoration for the auth forms: a soft fill
/// one step below the card surface, 14px corners, indigo focus ring.
InputDecoration authFieldDecoration(
  BuildContext context, {
  required String label,
  String? hint,
  IconData? icon,
  Widget? suffixIcon,
}) {
  final colors = context.colors;
  OutlineInputBorder border(Color color, [double width = 1]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.tile),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  return InputDecoration(
    labelText: label,
    hintText: hint,
    filled: true,
    fillColor: colors.background,
    prefixIcon: icon == null ? null : Icon(icon),
    prefixIconColor: colors.textAccent,
    suffixIcon: suffixIcon,
    border: border(colors.surfaceMuted),
    enabledBorder: border(colors.surfaceMuted),
    disabledBorder: border(colors.surfaceMuted),
    focusedBorder: border(colors.textAccent, 2),
    errorBorder: border(colors.error),
    focusedErrorBorder: border(colors.error, 2),
  );
}

/// A labeled text field in the auth forms.
class AuthTextField extends StatelessWidget {
  const new({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.icon,
    this.validator,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.enabled = true,
    this.onFieldSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final IconData? icon;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final bool enabled;
  final ValueChanged<String>? onFieldSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      autofillHints: autofillHints,
      enabled: enabled,
      onFieldSubmitted: onFieldSubmitted,
      decoration: authFieldDecoration(
        context,
        label: label,
        hint: hint,
        icon: icon,
      ),
    );
  }
}

/// A password field with a show/hide toggle.
class AuthPasswordField extends StatefulWidget {
  const new({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.validator,
    this.textInputAction,
    this.autofillHints,
    this.enabled = true,
    this.onFieldSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final String? Function(String?)? validator;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final bool enabled;
  final ValueChanged<String>? onFieldSubmitted;

  @override
  State<AuthPasswordField> createState() => _AuthPasswordFieldState();
}

class _AuthPasswordFieldState extends State<AuthPasswordField> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TextFormField(
      controller: widget.controller,
      validator: widget.validator,
      obscureText: !_visible,
      textInputAction: widget.textInputAction,
      autofillHints: widget.autofillHints,
      enabled: widget.enabled,
      onFieldSubmitted: widget.onFieldSubmitted,
      decoration: authFieldDecoration(
        context,
        label: widget.label,
        hint: widget.hint,
        icon: Icons.lock_outline_rounded,
        suffixIcon: IconButton(
          tooltip: _visible ? l10n.hidePassword : l10n.showPassword,
          icon: Icon(
            _visible
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
          ),
          onPressed: widget.enabled
              ? () => setState(() => _visible = !_visible)
              : null,
        ),
      ),
    );
  }
}

/// An inline message above a form: an error, or a success the user
/// must read before moving on (confirmation email sent, and so on).
class AuthBanner extends StatelessWidget {
  const new({super.key, required this.message, this.isError = true});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final background = isError ? colors.error : colors.primary;

    return Container(
      padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: background.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.tile),
        border: Border.all(color: background.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.mark_email_read_outlined,
            color: isError ? colors.error : colors.textAccent,
            size: 20,
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Text(
              message,
              style: textTheme.bodyMedium?.copyWith(color: colors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

/// The main action button of an auth form, with its loading state.
class AuthSubmitButton extends StatelessWidget {
  const new({
    super.key,
    required this.label,
    required this.isLoading,
    required this.onPressed,
  });

  final String label;
  final bool isLoading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: isLoading ? null : onPressed,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),
      child: isLoading
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Text(label),
    );
  }
}
