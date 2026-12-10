import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/theme/app_radius.dart';
import 'package:matjary/core/theme/app_spacing.dart';
import 'package:matjary/core/utils/price_formatter.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';
import 'package:matjary/features/catalog/presentation/widgets/catalog_image.dart';

/// One slide of the home carousel: a featured offer on a colorful
/// gradient stage with glows and rings, a big discount figure,
/// and the product photo as a floating arched card — the same
/// language as the product details hero. Each slide gets its own
/// gradient from [colorIndex] so the carousel never looks like
/// one flat color.
///
/// Tapping opens the product details. The layout is sized for
/// the Arabic two-line name plus a wrapped price row, so it
/// cannot overflow in either language.
class HomeHeroBanner extends StatelessWidget {
  const new({required this.product, this.colorIndex = 0, super.key});

  final ProductSummary product;
  final int colorIndex;

  static const _gradients = <List<Color>>[
    [Color(0xFF5B4BD6), Color(0xFF8B5CF6)],
    [Color(0xFF0F766E), Color(0xFF14B8A6)],
    [Color(0xFFB45309), Color(0xFFF59E0B)],
    [Color(0xFFBE123C), Color(0xFFF43F5E)],
    [Color(0xFF1D4ED8), Color(0xFF0EA5E9)],
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final discount = product.discountPercent;
    final gradient = _gradients[colorIndex % _gradients.length];

    return Container(
      height: 196,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: gradient,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Decorative shapes: soft circles and a ring, clipped by
          // the banner corners.
          const PositionedDirectional(
            top: -46,
            end: -30,
            child: _DecorCircle(size: 140, alpha: 0.14),
          ),
          const PositionedDirectional(
            bottom: -60,
            start: -24,
            child: _DecorCircle(size: 150, alpha: 0.10),
          ),
          PositionedDirectional(
            top: 18,
            start: 120,
            child: Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.22),
                  width: 10,
                ),
              ),
            ),
          ),
          if (discount != null)
            PositionedDirectional(
              bottom: 2,
              end: 118,
              child: ExcludeSemantics(
                child: Text(
                  '-$discount%',
                  style: textTheme.displaySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.20),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Wrap(
                        spacing: AppSpacing.s8,
                        runSpacing: AppSpacing.s4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: AppSpacing.s12,
                              vertical: AppSpacing.s4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.auto_awesome,
                                  size: 14,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: AppSpacing.s4),
                                Text(
                                  l10n.homeHeroEyebrow,
                                  style: textTheme.labelMedium?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (discount != null)
                            Container(
                              padding: const EdgeInsetsDirectional.symmetric(
                                horizontal: AppSpacing.s12,
                                vertical: AppSpacing.s4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF2A93B),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.pill,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFFF2A93B)
                                        .withValues(alpha: 0.55),
                                    blurRadius: 16,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: Text(
                                l10n.discountBadge(discount),
                                style: textTheme.labelMedium?.copyWith(
                                  color: const Color(0xFF3A2703),
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.s8),
                      Text(
                        product.nameFor(isArabic: isArabic),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s8),
                      Wrap(
                        spacing: AppSpacing.s8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            formatEgpPrice(product.price, l10n),
                            style: textTheme.titleLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (product.compareAtPrice != null)
                            Text(
                              formatEgpPrice(product.compareAtPrice!, l10n),
                              style: textTheme.bodySmall?.copyWith(
                                color: Colors.white.withValues(alpha: 0.8),
                                decoration: TextDecoration.lineThrough,
                                decorationColor: Colors.white.withValues(
                                  alpha: 0.8,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  0,
                  AppSpacing.s20,
                  AppSpacing.s20,
                  AppSpacing.s20,
                ),
                child: Transform.rotate(
                  angle: -3 * math.pi / 180,
                  child: Container(
                    width: 132,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(66),
                        bottom: Radius.circular(24),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.28),
                          blurRadius: 28,
                          offset: const Offset(0, 14),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: CatalogImage(
                      imageUrl: product.imageUrl,
                      memCacheWidth: 600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DecorCircle extends StatelessWidget {
  const new({required this.size, required this.alpha});

  final double size;
  final double alpha;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: alpha),
      ),
    );
  }
}
