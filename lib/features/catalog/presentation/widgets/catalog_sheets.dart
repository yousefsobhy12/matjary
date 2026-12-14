import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/theme/app_colors.dart';
import 'package:matjary/core/theme/app_spacing.dart';
import 'package:matjary/core/utils/price_formatter.dart';
import 'package:matjary/core/widgets/glass_sheet.dart';
import 'package:matjary/features/catalog/domain/entities/catalog_query.dart';

/// What the filter sheet returns when the user applies it: the
/// price bounds, availability and minimum rating in one value, so
/// the catalog reloads once, not once per control.
class CatalogFilterSelection {
  const new({
    required this.minPrice,
    required this.maxPrice,
    required this.inStockOnly,
    required this.minRating,
  });

  final double? minPrice;
  final double? maxPrice;
  final bool inStockOnly;
  final double? minRating;
}

/// Price presets instead of a slider: the catalog spans 100 to
/// 95,000 EGP, so a linear slider would spend most of its travel
/// on prices almost nothing costs. The bounds match how Egyptian
/// stores bucket prices.
const List<(double?, double?)> _pricePresets = [
  (null, null),
  (null, 500),
  (500, 2000),
  (2000, 10000),
  (10000, null),
];

const List<double?> _ratingOptions = [null, 4, 4.5];

/// The sort choices in a glass sheet, the current one checked.
/// Returns the picked sort, or null when dismissed.
Future<CatalogSort?> showCatalogSortSheet(
  BuildContext context, {
  required CatalogSort current,
}) {
  return showGlassSheet<CatalogSort>(
    context,
    builder: (sheetContext) {
      final l10n = sheetContext.l10n;
      final colors = sheetContext.colors;
      return SafeArea(
        top: false,
        child: Material(
          type: MaterialType.transparency,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.screen,
              AppSpacing.s8,
              AppSpacing.screen,
              AppSpacing.s24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.catalogSort,
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.s12),
                for (final sort in CatalogSort.values)
                  Semantics(
                    button: true,
                    selected: sort == current,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppSpacing.s12),
                      onTap: () => Navigator.of(sheetContext).pop(sort),
                      child: Padding(
                        padding: const EdgeInsetsDirectional.symmetric(
                          vertical: AppSpacing.s12,
                          horizontal: AppSpacing.s8,
                        ),
                        child: Row(
                          children: [
                            Expanded(child: Text(sortLabel(l10n, sort))),
                            if (sort == current)
                              Icon(Icons.check, color: colors.textAccent),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// The filters in a glass sheet: price range, availability and
/// minimum rating, applied together. Returns the selection, or
/// null when dismissed without applying.
Future<CatalogFilterSelection?> showCatalogFilterSheet(
  BuildContext context, {
  required CatalogQuery query,
}) {
  return showGlassSheet<CatalogFilterSelection>(
    context,
    builder: (sheetContext) => _FilterSheet(query: query),
  );
}

/// The localized name of a sort order, shared by the toolbar
/// button and the sort sheet.
String sortLabel(AppLocalizations l10n, CatalogSort sort) {
  return switch (sort) {
    CatalogSort.newest => l10n.catalogSortNewest,
    CatalogSort.priceLowToHigh => l10n.catalogSortPriceLow,
    CatalogSort.priceHighToLow => l10n.catalogSortPriceHigh,
    CatalogSort.topRated => l10n.catalogSortTopRated,
  };
}

class _FilterSheet extends StatefulWidget {
  const new({required this.query});

  final CatalogQuery query;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late (double?, double?) _price = (
    widget.query.minPrice,
    widget.query.maxPrice,
  );
  late bool _inStockOnly = widget.query.inStockOnly;
  late double? _minRating = widget.query.minRating;

  String _priceLabel(AppLocalizations l10n, (double?, double?) preset) {
    final (min, max) = preset;
    if (min == null && max == null) return l10n.catalogPriceAny;
    if (min == null) {
      return l10n.catalogPriceUpTo(formatEgpPrice(max!, l10n));
    }
    if (max == null) {
      return l10n.catalogPriceOver(formatEgpPrice(min, l10n));
    }
    return l10n.catalogPriceRange(
      formatEgpPrice(min, l10n),
      formatEgpPrice(max, l10n),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    return SafeArea(
      top: false,
      child: Material(
        type: MaterialType.transparency,
        child: SingleChildScrollView(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.screen,
            AppSpacing.s8,
            AppSpacing.screen,
            AppSpacing.s24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.catalogFilters,
                      style: textTheme.titleLarge,
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() {
                      _price = (null, null);
                      _inStockOnly = false;
                      _minRating = null;
                    }),
                    child: Text(l10n.catalogClearFilters),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s16),
              Text(l10n.catalogFilterPrice, style: textTheme.titleMedium),
              const SizedBox(height: AppSpacing.s8),
              Wrap(
                spacing: AppSpacing.s8,
                runSpacing: AppSpacing.s8,
                children: [
                  for (final preset in _pricePresets)
                    ChoiceChip(
                      label: Text(_priceLabel(l10n, preset)),
                      selected: _price == preset,
                      onSelected: (_) => setState(() => _price = preset),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.s20),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.catalogInStockOnly,
                      style: textTheme.titleMedium,
                    ),
                  ),
                  Switch(
                    value: _inStockOnly,
                    onChanged: (value) => setState(() => _inStockOnly = value),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s12),
              Text(l10n.catalogMinRating, style: textTheme.titleMedium),
              const SizedBox(height: AppSpacing.s8),
              Wrap(
                spacing: AppSpacing.s8,
                runSpacing: AppSpacing.s8,
                children: [
                  for (final rating in _ratingOptions)
                    ChoiceChip(
                      label: Text(
                        rating == null
                            ? l10n.catalogRatingAny
                            : l10n.catalogRatingAndUp(formatRating(rating)),
                      ),
                      selected: _minRating == rating,
                      onSelected: (_) => setState(() => _minRating = rating),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.s24),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(
                  CatalogFilterSelection(
                    minPrice: _price.$1,
                    maxPrice: _price.$2,
                    inStockOnly: _inStockOnly,
                    minRating: _minRating,
                  ),
                ),
                child: Text(l10n.catalogShowResults),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
