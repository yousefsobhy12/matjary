import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/theme/app_radius.dart';
import 'package:matjary/core/theme/app_spacing.dart';
import 'package:matjary/core/utils/price_formatter.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';
import 'package:matjary/features/catalog/presentation/widgets/catalog_image.dart';

/// The height a carousel slide needs at [textScale]: the eyebrow
/// row, a two-line name and one price row, measured from the
/// real styles so large text never overflows the card. The
/// previous formula capped the growth at text scale 2, so the
/// slide still overflowed when the user enlarged the font and
/// the display size together. The slide is deliberately compact
/// now — a small offer card, not a hero — so the floor is 148.
double homeHeroBannerHeight(double textScale, {bool isArabic = false}) {
  final scale = textScale < 1 ? 1.0 : textScale;
  final lineHeight = isArabic ? 1.5 : 1.3;
  final eyebrowHeight = 13 * scale * lineHeight + 8;
  final nameHeight = 2 * 18 * scale * 1.3;
  final priceHeight = 18 * scale * lineHeight;
  final textHeight =
      24 + eyebrowHeight + 8 + nameHeight + 8 + priceHeight;
  return textHeight + 12 > 148 ? textHeight + 12 : 148;
}

/// One slide of the home carousel: a featured offer on a colorful
/// gradient with one soft decorative circle and the product
/// photo as an arched card. Each slide gets its own gradient
/// from [colorIndex] so the carousel never looks like one flat
/// color.
///
/// Tapping opens the product details. The text column is built
/// from single rows that shrink instead of wrapping (eyebrow,
/// then price + compare-at), and the name flexes between them,
/// so long Arabic/English names and large prices cannot
/// overflow at any text scale. The discount badge rides on the
/// photo corner instead of sharing the text column.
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
            child: _DecorCircle(size: 140, alpha: 0.08),
          ),
          const PositionedDirectional(
            bottom: -60,
            start: -24,
            child: _DecorCircle(size: 150, alpha: 0.06),
          ),
          Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(AppSpacing.s12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // The eyebrow pill owns the whole text column.
                      // The discount badge used to sit next to it, but
                      // at large text scales the badge text alone is
                      // ~59pt wide, squeezing the pill to ~27pt and
                      // overflowing its 14pt icon by 18pt — so the
                      // badge now rides on the photo instead, like
                      // the discount badges on the product cards.
                      Flexible(
                        child: Container(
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
                              Flexible(
                                child: Text(
                                  l10n.homeHeroEyebrow,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.labelMedium?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s8),
                      Flexible(
                        child: Text(
                          product.nameFor(isArabic: isArabic),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            height: 1.3,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s8),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Row(
                          children: [
                            Text(
                              formatEgpPrice(product.price, l10n),
                              softWrap: false,
                              style: textTheme.titleLarge?.copyWith(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (product.compareAtPrice != null) ...[
                              const SizedBox(width: AppSpacing.s8),
                              Text(
                                formatEgpPrice(product.compareAtPrice!, l10n),
                                softWrap: false,
                                style: textTheme.bodySmall?.copyWith(
                                  color: Colors.white.withValues(alpha: 0.8),
                                  decoration: TextDecoration.lineThrough,
                                  decorationColor: Colors.white.withValues(
                                    alpha: 0.8,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  0,
                  AppSpacing.s12,
                  AppSpacing.s16,
                  AppSpacing.s12,
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 100,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(54),
                          bottom: Radius.circular(24),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.16),
                            blurRadius: 16,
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
                    if (discount != null)
                      PositionedDirectional(
                        bottom: 10,
                        end: -6,
                        child: Container(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: AppSpacing.s8,
                            vertical: AppSpacing.s4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF2A93B),
                            borderRadius: BorderRadius.circular(
                              AppRadius.pill,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.2),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Text(
                            l10n.discountBadge(discount),
                            style: textTheme.labelSmall?.copyWith(
                              color: const Color(0xFF3A2703),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                  ],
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
