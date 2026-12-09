import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/theme/app_radius.dart';
import 'package:matjary/core/theme/app_spacing.dart';
import 'package:matjary/core/utils/price_formatter.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';
import 'package:matjary/features/catalog/presentation/widgets/catalog_image.dart';

/// One slide of the home carousel: a featured offer on a colorful
/// gradient with decorative shapes, a big discount figure, and the
/// product photo as a slightly tilted card, like sale banners in
/// the big store apps. Each slide gets its own gradient from
/// [colorIndex] so the carousel never looks like one flat color.
///
/// Not tappable until product details land in S8. The layout is
/// sized for the Arabic two-line name plus a wrapped price row, so
/// it cannot overflow in either language.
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
      height: 184,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.card),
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
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            l10n.homeHeroEyebrow,
                            style: textTheme.labelMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (discount != null)
                            Container(
                              padding: const EdgeInsetsDirectional.symmetric(
                                horizontal: AppSpacing.s8,
                                vertical: AppSpacing.s4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.pill,
                                ),
                              ),
                              child: Text(
                                l10n.discountBadge(discount),
                                style: textTheme.labelMedium?.copyWith(
                                  color: gradient.first,
                                  fontWeight: FontWeight.w700,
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
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s8),
                      Wrap(
                        spacing: AppSpacing.s8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            formatEgpPrice(product.price, l10n),
                            style: textTheme.titleMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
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
                  angle: -4 * math.pi / 180,
                  child: Container(
                    width: 124,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppRadius.tile),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.22),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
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
