import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/theme/app_colors.dart';
import 'package:matjary/core/theme/app_spacing.dart';
import 'package:matjary/features/catalog/domain/entities/catalog_category.dart';
import 'package:matjary/features/catalog/presentation/widgets/catalog_image.dart';

/// A category in the home strip: a quiet photo circle on the
/// theme surface with a hairline border, name under it. Tapping
/// it opens the catalog already filtered to this category.
class CategoryTile extends StatelessWidget {
  const new({required this.category, required this.onTap, super.key});

  final CatalogCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    return SizedBox(
      width: 88,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.s20),
        child: Column(
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.surface,
                border: Border.all(
                  color: colors.outline.withValues(alpha: 0.35),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsetsDirectional.all(AppSpacing.s8),
                child: CatalogImage(
                  imageUrl: category.imageUrl,
                  fit: BoxFit.contain,
                  memCacheWidth: 240,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s8),
            Text(
              category.nameFor(isArabic: isArabic),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(fontWeight: FontWeight.w700, height: 1.3),
            ),
          ],
        ),
      ),
    );
  }
}
