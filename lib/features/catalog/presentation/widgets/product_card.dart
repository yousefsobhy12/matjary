import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/theme/app_colors.dart';
import 'package:matjary/core/theme/app_radius.dart';
import 'package:matjary/core/theme/app_spacing.dart';
import 'package:matjary/core/utils/price_formatter.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';
import 'package:matjary/features/catalog/presentation/widgets/catalog_image.dart';

/// The height a [ProductCard] of [cardWidth] needs: the square
/// photo plus the fixed name, rating and price rows under it.
/// Grids and rails size themselves with this instead of a fixed
/// extent, so no empty space is left under the price on narrow
/// screens. [textScale] grows the text rows with the system
/// font size.
double productCardHeight(double cardWidth, {double textScale = 1}) {
  final textRows = 45 * (textScale > 1 ? textScale : 1);
  return cardWidth + 77 + textRows;
}

/// [productCardHeight] for a grid of [availableWidth] using the
/// shared card gap and a 210pt maximum card width.
double productGridCardHeight(double availableWidth, {double textScale = 1}) {
  const maxCardWidth = 210.0;
  const gap = AppSpacing.cardGap;
  final columns = ((availableWidth + gap) / (maxCardWidth + gap)).ceil();
  final cardWidth = (availableWidth - (columns - 1) * gap) / columns;
  return productCardHeight(cardWidth, textScale: textScale);
}

/// A product in a list: a big arched photo first, then name, a
/// rating pill and a bold price with its discount — the stage
/// language of the product details page. Tapping opens the
/// product details.
class ProductCard extends StatelessWidget {
  const new({required this.product, super.key, this.onTap});

  final ProductSummary product;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final name = product.nameFor(isArabic: isArabic);
    final discount = product.discountPercent;

    return Semantics(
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
          elevation: 3,
          shadowColor: colors.primary.withValues(alpha: 0.18),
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
                        aspectRatio: 1,
                        child: ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(44),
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
                            duration: const Duration(milliseconds: 450),
                            curve: Curves.easeOutBack,
                            builder: (context, value, child) =>
                                Transform.scale(scale: value, child: child),
                            child: _Badge(
                              label: l10n.discountBadge(discount),
                              background: colors.accent,
                              foreground: colors.onAccent,
                              glow: true,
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
                  // Fixed two-line height, so prices line up across
                  // cards whatever the name length.
                  SizedBox(
                    height: 44,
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
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: AppSpacing.s8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: colors.accent.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.star, size: 15, color: colors.accentText),
                          const SizedBox(width: AppSpacing.s4),
                          Text(
                            formatRating(product.rating),
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.s4),
                          Text(
                            '(${product.ratingCount})',
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s4),
                  // One line always: a long price pair scales down
                  // instead of wrapping and stretching the card.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Row(
                      children: [
                        Text(
                          formatEgpPrice(product.price, l10n),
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
    );
  }
}

class _Badge extends StatelessWidget {
  const new({
    required this.label,
    required this.background,
    required this.foreground,
    this.glow = false,
  });

  final String label;
  final Color background;
  final Color foreground;

  /// A soft amber halo, for the discount badge.
  final bool glow;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacing.s8,
        vertical: AppSpacing.s4,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        boxShadow: glow
            ? [
                BoxShadow(
                  color: background.withValues(alpha: 0.55),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ]
            : null,
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: foreground, fontWeight: FontWeight.w800),
      ),
    );
  }
}
