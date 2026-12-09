import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/theme/app_colors.dart';
import 'package:matjary/core/theme/app_spacing.dart';
import 'package:matjary/features/catalog/domain/entities/catalog_category.dart';
import 'package:matjary/features/catalog/presentation/widgets/catalog_image.dart';

/// A category in the home strip: a circular photo tile with its
/// name under it, like the big store apps.
///
/// Not tappable yet by design: the catalog with category filtering
/// lands in S7, and the tile gains its tap target then instead of
/// pretending to navigate now.
class CategoryTile extends StatelessWidget {
  const new({required this.category, super.key});

  final CatalogCategory category;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    return SizedBox(
      width: 80,
      child: Column(
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              border: Border.all(color: colors.surfaceMuted),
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
            style: Theme.of(context).textTheme.labelMedium,
          ),
        ],
      ),
    );
  }
}
