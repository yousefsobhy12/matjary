import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/theme/app_colors.dart';
import 'package:matjary/core/theme/app_radius.dart';

/// Tint alpha for modal glass (sheets, dialogs): half tint over a light
/// barrier keeps the blurred page visible while text stays readable.
/// Proven values from Evolo's visual tests.
const double modalGlassTintAlpha = 0.5;

/// The light barrier behind modal glass: black at 0.18 alpha.
const Color modalGlassBarrierColor = Color(0x2E000000);

/// A frosted-glass surface in the iOS 17 style, adapted from Evolo.
///
/// Built only from Flutter's [BackdropFilter] — no glass package. Use it
/// for floating surfaces only (bottom nav, sheets, dialogs, the floating
/// buy bar, the tracking card over the map), never for product cards:
/// blur over scrolling lists costs performance and readability.
class GlassSurface extends StatelessWidget {
  const new({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(
      Radius.circular(AppRadius.glass),
    ),
    this.blurSigma = 16,
    this.tint,
    this.tintAlpha = 0.8,
    this.padding,
  });

  final BorderRadius borderRadius;
  final double blurSigma;

  /// The color washed over the blur. Defaults to the theme surface.
  final Color? tint;
  final double tintAlpha;
  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: (tint ?? colors.surface).withValues(alpha: tintAlpha),
              borderRadius: borderRadius,
              // Hairline rim: white in Dark, black in Light, like the edge
              // light on real glass.
              border: Border.all(
                color: dark
                    ? Colors.white.withValues(alpha: 0.2)
                    : Colors.black.withValues(alpha: 0.08),
              ),
            ),
            child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
          ),
        ),
      ),
    );
  }
}
