import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/theme/app_colors.dart';
import 'package:matjary/core/theme/app_spacing.dart';
import 'package:matjary/features/catalog/domain/entities/catalog_category.dart';
import 'package:matjary/features/catalog/presentation/widgets/catalog_image.dart';

/// The height a category tile needs at [textScale]: the 76pt
/// photo circle, the gap, and a two-line labelLarge name at
/// height 1.3. A fixed 130pt strip used to overflow by 14pt at
/// large text scales because the name alone needs more room
/// than the strip allowed.
double categoryTileHeight({double textScale = 1}) {
  final scale = textScale < 1 ? 1.0 : textScale;
  return 76 + AppSpacing.s8 + 2 * 16 * scale * 1.3 + 4;
}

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
      child: MergeSemantics(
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
      ),
    );
  }
}
