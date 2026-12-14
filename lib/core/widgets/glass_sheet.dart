import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/theme/app_radius.dart';
import 'package:matjary/core/widgets/glass_surface.dart';

/// Opens [builder]'s content in a bottom sheet with the same frosted glass
/// as Evolo's sheets: half tint over a light barrier, so the page behind
/// shows blurred through it.
///
/// One helper for every sheet in the app, so the sheets cannot drift apart.
/// The drag handle is drawn on the glass itself — the stock handle would
/// float in a transparent strip above the panel — and the content stays
/// the sheet's own job.
Future<T?> showGlassSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  final reduceMotion = MediaQuery.disableAnimationsOf(context);
  return showModalBottomSheet<T>(
    context: context,
    sheetAnimationStyle: reduceMotion ? AnimationStyle.noAnimation : null,
    // Lets the sheet be taller than half the screen.
    isScrollControlled: true,
    useSafeArea: true,
    // Above the shell: the glass nav bar must not cover the sheet.
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    barrierColor: modalGlassBarrierColor,
    builder: (sheetContext) => GlassSurface(
      tintAlpha: modalGlassTintAlpha,
      // Only the top corners: the sheet sits on the bottom edge.
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppRadius.glass),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _DragHandle(),
          // Loose: the sheet stays as tall as its content, up to the screen.
          Flexible(child: builder(sheetContext)),
        ],
      ),
    ),
  );
}

/// The grabber on top of the glass: the stock 32x4 pill, in the theme's
/// drag-handle color.
class _DragHandle extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color =
        theme.bottomSheetTheme.dragHandleColor ??
        theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.4);

    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 8, bottom: 4),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(2),
        ),
        child: const SizedBox(width: 32, height: 4),
      ),
    );
  }
}

/// A glass confirmation dialog: title, body, one filled
/// primary action and one quiet secondary action, in the same
/// modal glass as [showGlassSheet]. Every confirm in the app
/// (sign out, cancel order, delete address, leave a pending
/// payment) goes through here so they cannot drift apart.
///
/// Returns true when the confirm action is chosen, false on
/// the dismiss action or a barrier tap. [confirmIsPrimary]
/// flips which action is filled: leaving a still-confirming
/// payment keeps "stay" filled, because staying is the safe
/// choice. The entrance is a short fade-and-rise, removed
/// entirely when the system asks for reduced motion.
Future<bool> showGlassConfirmDialog(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmLabel,
  required String dismissLabel,
  bool confirmIsPrimary = true,
}) async {
  final reduceMotion = MediaQuery.disableAnimationsOf(context);
  final confirmed = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: dismissLabel,
    barrierColor: modalGlassBarrierColor,
    transitionDuration: reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 200),
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      if (reduceMotion) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1).animate(curved),
          child: child,
        ),
      );
    },
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      final primary = FilledButton(
        onPressed: () => Navigator.of(dialogContext).pop(confirmIsPrimary),
        child: Text(confirmIsPrimary ? confirmLabel : dismissLabel),
      );
      final secondary = TextButton(
        onPressed: () => Navigator.of(dialogContext).pop(!confirmIsPrimary),
        child: Text(confirmIsPrimary ? dismissLabel : confirmLabel),
      );
      return Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: GlassSurface(
          tintAlpha: modalGlassTintAlpha,
          padding: const EdgeInsetsDirectional.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: Theme.of(dialogContext).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(body, style: Theme.of(dialogContext).textTheme.bodyMedium),
              const SizedBox(height: 24),
              primary,
              const SizedBox(height: 8),
              secondary,
            ],
          ),
        ),
      );
    },
  );
  return confirmed ?? false;
}
