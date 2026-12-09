import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/theme/app_colors.dart';
import 'package:matjary/core/theme/app_radius.dart';
import 'package:matjary/core/theme/app_spacing.dart';
import 'package:matjary/core/utils/price_formatter.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';
import 'package:matjary/features/catalog/presentation/widgets/catalog_image.dart';

/// One slide of the home carousel: a featured product on a bold
/// gradient banner, photo large beside its name and offer price,
/// like the big store apps. Not tappable until product details
/// land in S8.
///
/// The layout is sized for the Arabic two-line name plus a wrapped
/// price row, so it cannot overflow in either language.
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

    return Container(
      height: 184,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.card),
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [colors.primary, colors.textAccent],
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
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
                          color: colors.onPrimary,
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
                            color: colors.accent,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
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
                  const SizedBox(height: AppSpacing.s8),
                  Text(
                    product.nameFor(isArabic: isArabic),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleLarge?.copyWith(
                      color: colors.onPrimary,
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
                          color: colors.onPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (product.compareAtPrice != null)
                        Text(
                          formatEgpPrice(product.compareAtPrice!, l10n),
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.onPrimary.withValues(alpha: 0.75),
                            decoration: TextDecoration.lineThrough,
                            decorationColor: colors.onPrimary.withValues(
                              alpha: 0.75,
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
              AppSpacing.s16,
              AppSpacing.s16,
              AppSpacing.s16,
            ),
            child: Container(
              width: 132,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppRadius.tile),
              ),
              clipBehavior: Clip.antiAlias,
              child: CatalogImage(
                imageUrl: product.imageUrl,
                memCacheWidth: 600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
