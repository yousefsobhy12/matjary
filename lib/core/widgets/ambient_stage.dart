import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/theme/app_colors.dart';

/// The ambient brand stage first used on the product details
/// hero: an indigo/amber gradient with soft glows and thin rings
/// (deep navy in Dark). Screens place their header content over
/// it so the whole app speaks one design language.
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
                    ? const [
                        Color(0xFF241A5E),
                        Color(0xFF0A1628),
                        Color(0xFF12233C),
                      ]
                    : const [
                        Color(0xFFE3DEFF),
                        Color(0xFFF2F5FA),
                        Color(0xFFFFE9C4),
                      ],
              ),
            ),
          ),
        ),
        PositionedDirectional(
          top: -90,
          end: -50,
          child: _Glow(color: colors.accent, size: 240),
        ),
        PositionedDirectional(
          bottom: -70,
          start: -70,
          child: _Glow(color: colors.primary, size: 280),
        ),
        PositionedDirectional(
          top: 40,
          start: -100,
          child: _Ring(size: 210, dark: dark),
        ),
        PositionedDirectional(
          bottom: -60,
          end: -50,
          child: _Ring(size: 160, dark: dark),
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
            colors: [color.withValues(alpha: 0.38), color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}

/// A thin decorative ring over the stage gradient.
class _Ring extends StatelessWidget {
  const new({required this.size, required this.dark});

  final double size;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: (dark ? Colors.white : Colors.black).withValues(alpha: 0.14),
          ),
        ),
      ),
    );
  }
}
