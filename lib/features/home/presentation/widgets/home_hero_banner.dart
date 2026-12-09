import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/theme/app_colors.dart';
import 'package:matjary/core/theme/app_radius.dart';
import 'package:matjary/core/theme/app_spacing.dart';
import 'package:matjary/core/utils/price_formatter.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';
import 'package:matjary/features/catalog/presentation/widgets/catalog_image.dart';

/// The home banner: the top featured product, photo large beside
/// its name and offer price, so the store looks like a store from
/// the first screen. Like the cards, it is not tappable until
/// product details land in S8.
class HomeHeroBanner extends StatelessWidget {
  const new({required this.product, super.key});

  final ProductSummary product;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final discount = product.discountPercent;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: 168,
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      l10n.homeHeroEyebrow,
                      style: textTheme.labelMedium?.copyWith(
                        color: colors.accentText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s4),
                    Text(
                      product.nameFor(isArabic: isArabic),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleLarge,
                    ),
                    const SizedBox(height: AppSpacing.s8),
                    Wrap(
                      spacing: AppSpacing.s8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          formatEgpPrice(product.price, l10n),
                          style: textTheme.titleMedium?.copyWith(
                            color: colors.textAccent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (product.compareAtPrice != null)
                          Text(
                            formatEgpPrice(product.compareAtPrice!, l10n),
                            style: textTheme.bodySmall?.copyWith(
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                        if (discount != null)
                          Container(
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: AppSpacing.s8,
                              vertical: AppSpacing.s4,
                            ),
                            decoration: BoxDecoration(
                              color: colors.accent,
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                            ),
                            child: Text(
                              l10n.discountBadge(discount),
                              style: textTheme.labelMedium?.copyWith(
                                color: colors.onAccent,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(
              width: 150,
              height: double.infinity,
              child: CatalogImage(
                imageUrl: product.imageUrl,
                memCacheWidth: 600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
