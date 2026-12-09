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
  return showModalBottomSheet<T>(
    context: context,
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
