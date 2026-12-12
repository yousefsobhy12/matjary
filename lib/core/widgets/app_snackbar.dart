import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/theme/app_colors.dart';
import 'package:matjary/core/theme/app_radius.dart';
import 'package:matjary/core/theme/app_spacing.dart';
import 'package:matjary/core/widgets/app_nav_bar.dart';

/// What a snackbar is telling the user, which picks its icon
/// and accent color.
enum AppSnackBarKind {
  /// Something worked: added to cart, profile saved.
  success,

  /// Something failed and the user may want to retry.
  error,

  /// A neutral note.
  info,
}

/// Shows the app's snackbar: a compact floating card above the
/// floating bars, with an icon, the message, an optional action
/// and a close button, and a progress bar counting down to
/// when it leaves on its own.
///
/// This replaces the stock Material snackbar, whose defaults
/// hurt here: with an action it never times out, so it sat on
/// screen covering the buy bar and the cart summary, and its
/// inverse-surface slab is oversized next to the app's calm
/// cards. The shape follows the snackbar packages on pub.dev
/// (another_flushbar, toastification) as reference — timed
/// auto-dismiss with a progress bar, a close button, swipe to
/// dismiss, an icon slot — without taking a dependency for
/// what the framework already provides.
///
/// Behavior:
/// - Leaves on its own after 4 seconds with an action, 3
///   without; the progress bar depletes over the same span.
/// - Holding a finger on it pauses the countdown (and the
///   bar), so a message can be read or an action aimed at.
/// - The close button and a downward swipe dismiss it at once.
/// - A new snackbar replaces the current one instead of
///   queueing behind it, so rapid taps never stack stale
///   messages the user has to wait through.
void showAppSnackBar(
  BuildContext context, {
  required String message,
  AppSnackBarKind kind = AppSnackBarKind.info,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  showAppSnackBarOn(
    ScaffoldMessenger.of(context),
    bottomMargin: appSnackBarBottomMargin(context),
    message: message,
    kind: kind,
    actionLabel: actionLabel,
    onAction: onAction,
  );
}

/// The bottom margin that lands the snackbar the same small
/// gap above the floating bars on every screen.
///
/// The card's bottom edge should sit at [AppNavBar.clearance]
/// from the screen bottom — above the nav pill in the shell,
/// above the buy bar on the product page. But a Scaffold with
/// a bottom bar already lifts its snackbars by that bar's
/// whole height, so inside the shell the margin is only the
/// remaining gap; adding the full clearance there lifted the
/// card twice and left a slab of empty space under it, while
/// the product page (no bottom bar) looked right.
double appSnackBarBottomMargin(BuildContext context) {
  final hasBottomBar =
      Scaffold.maybeOf(context)?.widget.bottomNavigationBar != null;
  final scaffoldLift = hasBottomBar
      ? MediaQuery.paddingOf(context).bottom
      : 0.0;
  return AppNavBar.clearance(context) - scaffoldLift;
}

/// [showAppSnackBar] for a messenger captured before an await.
///
/// Removing a cart line unmounts its row, so by the time the
/// removal lands there is no mounted context left to show the
/// confirmation from — the caller captures the messenger (and
/// the margin) first, then shows on it.
void showAppSnackBarOn(
  ScaffoldMessengerState messenger, {
  required double bottomMargin,
  required String message,
  AppSnackBarKind kind = AppSnackBarKind.info,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final duration = actionLabel != null
      ? const Duration(seconds: 4)
      : const Duration(seconds: 3);
  // A token per snackbar: when one replaces another, the old
  // content is still mounted during its exit animation, and
  // its countdown finishing must not hide the new one.
  final id = ++_latestSnackBarId;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        // The content owns the countdown (progress bar, pause
        // on hold), so the SnackBar itself must not time out
        // first — and with an action the stock default would
        // never time out at all.
        persist: true,
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        padding: EdgeInsets.zero,
        margin: EdgeInsetsDirectional.fromSTEB(
          AppSpacing.screen,
          0,
          AppSpacing.screen,
          // Above the floating nav bar, which also clears the
          // product page's floating buy bar.
          bottomMargin,
        ),
        content: _AppSnackBarContent(
          id: id,
          message: message,
          kind: kind,
          actionLabel: actionLabel,
          onAction: onAction,
          duration: duration,
        ),
      ),
    );
}

int _latestSnackBarId = 0;

class _AppSnackBarContent extends StatefulWidget {
  const new({
    required this.id,
    required this.message,
    required this.kind,
    required this.actionLabel,
    required this.onAction,
    required this.duration,
  });

  final int id;
  final String message;
  final AppSnackBarKind kind;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Duration duration;

  @override
  State<_AppSnackBarContent> createState() => _AppSnackBarContentState();
}

class _AppSnackBarContentState extends State<_AppSnackBarContent>
    with SingleTickerProviderStateMixin {
  late final AnimationController _countdown;

  @override
  void initState() {
    super.initState();
    _countdown =
        AnimationController(vsync: this, duration: widget.duration)
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed) _dismiss();
          })
          ..forward();
  }

  @override
  void dispose() {
    _countdown.dispose();
    super.dispose();
  }

  /// Hides this snackbar, unless a newer one has already
  /// replaced it — then this content is only animating out
  /// and must not hide its replacement.
  void _dismiss() {
    if (!mounted || widget.id != _latestSnackBarId) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
  }

  void _pause() => _countdown.stop();

  void _resume() {
    if (!_countdown.isCompleted) _countdown.forward();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final (icon, iconColor, iconBackground, progressColor) =
        switch (widget.kind) {
          AppSnackBarKind.success => (
            Icons.check_circle_outline,
            colors.textAccent,
            colors.primary.withValues(alpha: 0.12),
            colors.primary,
          ),
          AppSnackBarKind.error => (
            Icons.error_outline,
            colors.error,
            colors.error.withValues(alpha: 0.12),
            colors.error,
          ),
          AppSnackBarKind.info => (
            Icons.info_outline,
            colors.textSecondary,
            colors.surfaceMuted,
            colors.primary,
          ),
        };
    final actionLabel = widget.actionLabel;

    return GestureDetector(
      // Holding the bar pauses its countdown, so the message
      // can be read and the action aimed at without racing it.
      onTapDown: (_) => _pause(),
      onTapUp: (_) => _resume(),
      onTapCancel: _resume,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(
            color: colors.outline.withValues(alpha: 0.16),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacing.s12,
                AppSpacing.s4,
                AppSpacing.s4,
                AppSpacing.s4,
              ),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: iconBackground,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 16, color: iconColor),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  Expanded(
                    child: Text(
                      widget.message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (actionLabel != null)
                    TextButton(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: AppSpacing.s8,
                        ),
                        minimumSize: const Size(0, 36),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: () {
                        _dismiss();
                        widget.onAction?.call();
                      },
                      child: Text(actionLabel),
                    ),
                  IconButton(
                    tooltip: l10n.close,
                    icon: const Icon(Icons.close, size: 18),
                    color: colors.textSecondary,
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 36,
                      minHeight: 36,
                    ),
                    onPressed: _dismiss,
                  ),
                ],
              ),
            ),
            AnimatedBuilder(
              animation: _countdown,
              builder: (context, child) {
                return LinearProgressIndicator(
                  // Depletes like a countdown: what is left of
                  // the bar is the time left on screen.
                  value: 1 - _countdown.value,
                  minHeight: 3,
                  backgroundColor: colors.surfaceMuted,
                  valueColor: AlwaysStoppedAnimation(progressColor),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
