import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/theme/app_colors.dart';

/// The ambient brand stage: a calm indigo gradient with one
/// faint glow (deep navy in Dark). Screens place their header
/// content over it so the whole app speaks one design language
/// without shouting.
///
/// When [scrollOffset] is given, the glows and rings drift a
/// little as the page scrolls (parallax), unless the system asks
/// for reduced motion. Only the decoration rebuilds on scroll,
/// never [child].
class AmbientStage extends StatelessWidget {
  const new({required this.child, super.key, this.scrollOffset});

  final Widget child;

  /// Page scroll offset driving the decoration parallax.
  final ValueNotifier<double>? scrollOffset;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final decoration = Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
                colors: dark
                    ? const [Color(0xFF141E38), Color(0xFF0A1628)]
                    : const [Color(0xFFECE9FB), Color(0xFFF2F5FA)],
              ),
            ),
          ),
        ),
        PositionedDirectional(
          top: -120,
          end: -80,
          child: _Glow(color: colors.primary, size: 260),
        ),
      ],
    );

    return ClipRect(
      child: Stack(
        children: [
          Positioned.fill(
            child: scrollOffset == null || reduceMotion
                ? decoration
                : ValueListenableBuilder<double>(
                    valueListenable: scrollOffset!,
                    builder: (context, offset, child) {
                      final shift = math.min(offset, 320) * 0.14;
                      return Transform.translate(
                        offset: Offset(0, shift),
                        child: child,
                      );
                    },
                    child: decoration,
                  ),
          ),
          child,
        ],
      ),
    );
  }
}

/// A soft radial glow in a brand color.
class _Glow extends StatelessWidget {
  const new({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color.withValues(alpha: 0.14), color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}
