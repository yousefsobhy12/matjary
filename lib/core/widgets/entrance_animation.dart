import 'package:material_ui/material_ui.dart';

/// A gentle fade-and-rise when content first appears, staggered
/// by [index] so grids and rails cascade in instead of popping.
///
/// Hand-rolled on [TweenAnimationBuilder] — no animation package
/// needed for entrance motion. Disabled when the system asks
/// for reduced motion.
class EntranceAnimation extends StatelessWidget {
  const new({super.key, required this.child, this.index = 0});

  final Widget child;

  /// Position in its list; later items start a little later,
  /// capped so deep scroll positions never wait.
  final int index;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final delayMs = (index.clamp(0, 8)) * 45;
    const durationMs = 420;
    final totalMs = delayMs + durationMs;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: totalMs),
      curve: Interval(delayMs / totalMs, 1, curve: Curves.easeOutCubic),
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 16 * (1 - value)),
            child: Transform.scale(
              scale: 0.97 + 0.03 * value,
              child: child,
            ),
          ),
        );
      },
      child: child,
    );
  }
}
