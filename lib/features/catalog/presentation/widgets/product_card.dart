import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/theme/app_colors.dart';
import 'package:matjary/core/theme/app_radius.dart';
import 'package:matjary/core/theme/app_spacing.dart';
import 'package:matjary/core/utils/price_formatter.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';
import 'package:matjary/features/catalog/presentation/widgets/catalog_image.dart';

/// The height a [ProductCard] of [cardWidth] needs: the 4:3
/// photo plus the name, rating and price rows under it. Grids
/// and rails size themselves with this instead of a fixed
/// extent, so no empty space is left under the price on narrow
/// screens.
///
/// Every text row is measured from the real styles, so the card
/// grows with the system font size instead of clipping: the
/// name is two bodyLarge lines at height 1.35, the rating pill
/// is one bodySmall line plus its vertical padding, and the
/// price is one titleLarge line. Arabic lines are taller
/// (height 1.5) than Latin ones (1.3), so [isArabic] matters.
/// A fixed 44pt name box used to clip the second line at large
/// text scales and let the rating pill paint over it.
double productCardHeight(
  double cardWidth, {
  double textScale = 1,
  bool isArabic = false,
}) {
  final scale = textScale < 1 ? 1.0 : textScale;
  final lineHeight = isArabic ? 1.5 : 1.3;
  final nameHeight = 2 * 16 * scale * 1.35;
  final ratingHeight = 13 * scale * lineHeight + 4;
  final priceHeight = 18 * scale * lineHeight;
  // Card padding (12 top + 12 bottom) and the gaps between the
  // rows, plus a little slack so descenders never touch the
  // row below.
  return cardWidth * 0.75 + 28 + nameHeight + ratingHeight + priceHeight;
}

/// [productCardHeight] for a grid of [availableWidth] using the
/// shared card gap and a 210pt maximum card width.
double productGridCardHeight(
  double availableWidth, {
  double textScale = 1,
  bool isArabic = false,
}) {
  const maxCardWidth = 210.0;
  const gap = AppSpacing.cardGap;
  // At least one column even for a degenerate (zero or
  // negative) width, so the height never divides by zero.
  final columns = ((availableWidth + gap) / (maxCardWidth + gap)).ceil().clamp(
    1,
    100,
  );
  final cardWidth = (availableWidth - (columns - 1) * gap) / columns;
  return productCardHeight(cardWidth, textScale: textScale, isArabic: isArabic);
}

/// A product in a list: a big arched photo first, then name, a
/// rating pill and a bold price with its discount — the stage
/// language of the product details page. Tapping opens the
/// product details.
///
/// [saveButton] is the wishlist heart, shown over the photo's
/// far corner when a screen wants it; cards that do not pass one
/// simply have no heart, so the same card renders in rails that
/// stay read-only.
class ProductCard extends StatelessWidget {
  const new({required this.product, super.key, this.onTap, this.saveButton});

  final ProductSummary product;
  final VoidCallback? onTap;
  final Widget? saveButton;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final name = product.nameFor(isArabic: isArabic);
    final discount = product.discountPercent;

    // The save button sits outside the card's semantics node:
    // inside ExcludeSemantics the heart would be unreachable
    // for screen readers. Its 48dp target is offset so the
    // visual circle stays where it was on the photo corner
    // (card padding 12 + 8 inset - 7 target slack).
    return Stack(
      children: [
        Semantics(
          container: true,
          button: onTap != null,
          onTap: onTap,
          label: l10n.productCardSemantics(
            name,
            formatEgpPrice(product.price, l10n),
          ),
          child: ExcludeSemantics(
            child: Card(
              clipBehavior: Clip.antiAlias,
              elevation: 1,
              shadowColor: Colors.black.withValues(alpha: 0.10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: BorderSide(color: colors.outline.withValues(alpha: 0.14)),
              ),
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(AppSpacing.s12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Stack(
                        children: [
                          AspectRatio(
                            aspectRatio: 4 / 3,
                            child: ClipRRect(
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(36),
                                bottom: Radius.circular(18),
                              ),
                              child: CatalogImage(
                                imageUrl: product.imageUrl,
                                memCacheWidth: 480,
                              ),
                            ),
                          ),
                          if (discount != null)
                            PositionedDirectional(
                              top: AppSpacing.s8,
                              start: AppSpacing.s8,
                              child: TweenAnimationBuilder<double>(
                                tween: Tween(begin: 0, end: 1),
                                duration:
                                    MediaQuery.disableAnimationsOf(context)
                                    ? Duration.zero
                                    : const Duration(milliseconds: 450),
                                curve: Curves.easeOutBack,
                                builder: (context, value, child) =>
                                    Transform.scale(scale: value, child: child),
                                child: _Badge(
                                  label: l10n.discountBadge(discount),
                                  background: colors.accent,
                                  foreground: colors.onAccent,
                                ),
                              ),
                            ),
                          if (product.isOutOfStock)
                            PositionedDirectional(
                              bottom: AppSpacing.s8,
                              start: AppSpacing.s8,
                              child: _Badge(
                                label: l10n.outOfStock,
                                background: colors.surface,
                                foreground: colors.error,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.s12),
                      // Two-line height measured from the real style,
                      // so prices line up across cards whatever the
                      // name length, and a large system font still
                      // gets both lines instead of clipping the
                      // second one under the rating pill.
                      SizedBox(
                        height:
                            2 *
                            16 *
                            MediaQuery.textScalerOf(context).scale(1) *
                            1.35,
                        child: Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            height: 1.35,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s4),
                      // The pill shrinks instead of overflowing the
                      // card when the rating text gets very large.
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Container(
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: AppSpacing.s8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colors.accent.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.star,
                                  size: 15,
                                  color: colors.accentText,
                                ),
                                const SizedBox(width: AppSpacing.s4),
                                Text(
                                  formatRating(product.rating),
                                  softWrap: false,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: colors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.s4),
                                Text(
                                  '(${product.ratingCount})',
                                  softWrap: false,
                                  style: textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s4),
                      // One line always: a long price pair scales down
                      // instead of wrapping and stretching the card.
                      // softWrap false keeps the currency label glued
                      // to its amount instead of dropping to a second
                      // line at large text scales.
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Row(
                          children: [
                            Text(
                              formatEgpPrice(product.price, l10n),
                              softWrap: false,
                              style: textTheme.titleLarge?.copyWith(
                                fontSize: 18,
                                color: colors.textAccent,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (product.compareAtPrice != null) ...[
                              const SizedBox(width: AppSpacing.s8),
                              Text(
                                formatEgpPrice(product.compareAtPrice!, l10n),
                                softWrap: false,
                                style: textTheme.bodySmall?.copyWith(
                                  decoration: TextDecoration.lineThrough,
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
            ),
          ),
        ),
        if (saveButton != null)
          PositionedDirectional(
            top: AppSpacing.s12 + AppSpacing.s8 - 7,
            end: AppSpacing.s12 + AppSpacing.s8 - 7,
            child: saveButton!,
          ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const new({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacing.s6,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: foreground, fontWeight: FontWeight.w800),
      ),
    );
  }
}
