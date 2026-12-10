import 'package:equatable/equatable.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';

/// How catalog results are ordered. Every order ends with a stable
/// tie-break in the data layer, so pagination never repeats or
/// skips a product between pages.
enum CatalogSort {
  /// Most recently added first.
  newest,

  /// Cheapest first.
  priceLowToHigh,

  /// Most expensive first.
  priceHighToLow,

  /// Best rated first.
  topRated,
}

/// One catalog request: the search text, the filters, the sort and
/// the page, as a single value the cubit can compare, keep and
/// retry.
///
/// A null filter means "no restriction". [page] is zero-based and
/// [pageSize] is how many products one page holds; changing any
/// other field starts again from the first page (the cubit owns
/// that rule).
class CatalogQuery extends Equatable {
  const new({
    this.searchText = '',
    this.categoryId,
    this.minPrice,
    this.maxPrice,
    this.inStockOnly = false,
    this.minRating,
    this.sort = CatalogSort.newest,
    this.page = 0,
    this.pageSize = 20,
  });

  /// Free text matched against the Arabic and English names.
  final String searchText;

  /// Restricts to one category when set.
  final String? categoryId;

  /// Inclusive EGP price bounds, when set.
  final double? minPrice;
  final double? maxPrice;

  /// Hides out-of-stock products when true.
  final bool inStockOnly;

  /// Minimum average rating (0 to 5), when set.
  final double? minRating;

  final CatalogSort sort;
  final int page;
  final int pageSize;

  /// Filters beyond search and category: what the filter button
  /// badges, so the user can see why the list is shorter.
  int get activeFilterCount =>
      (minPrice != null || maxPrice != null ? 1 : 0) +
      (inStockOnly ? 1 : 0) +
      (minRating != null ? 1 : 0);

  /// True when nothing narrows the catalog down: the empty state
  /// only offers "clear filters" when there is something to clear.
  bool get isDefault =>
      searchText.trim().isEmpty && categoryId == null && activeFilterCount == 0;

  static const Object _unset = Object();

  CatalogQuery copyWith({
    String? searchText,
    Object? categoryId = _unset,
    Object? minPrice = _unset,
    Object? maxPrice = _unset,
    bool? inStockOnly,
    Object? minRating = _unset,
    CatalogSort? sort,
    int? page,
    int? pageSize,
  }) {
    return CatalogQuery(
      searchText: searchText ?? this.searchText,
      categoryId: identical(categoryId, _unset)
          ? this.categoryId
          : categoryId as String?,
      minPrice: identical(minPrice, _unset)
          ? this.minPrice
          : minPrice as double?,
      maxPrice: identical(maxPrice, _unset)
          ? this.maxPrice
          : maxPrice as double?,
      inStockOnly: inStockOnly ?? this.inStockOnly,
      minRating: identical(minRating, _unset)
          ? this.minRating
          : minRating as double?,
      sort: sort ?? this.sort,
      page: page ?? this.page,
      pageSize: pageSize ?? this.pageSize,
    );
  }

  @override
  List<Object?> get props => [
    searchText,
    categoryId,
    minPrice,
    maxPrice,
    inStockOnly,
    minRating,
    sort,
    page,
    pageSize,
  ];
}

/// One page of catalog results plus the full match count, so the
/// screen can say "55 products" and know whether scrolling further
/// loads more.
class ProductPage extends Equatable {
  const new({
    required this.products,
    required this.totalCount,
    required this.page,
    required this.pageSize,
  });

  final List<ProductSummary> products;

  /// Every product matching the query, across all pages.
  final int totalCount;

  final int page;
  final int pageSize;

  bool get hasMore => (page + 1) * pageSize < totalCount;

  @override
  List<Object?> get props => [products, totalCount, page, pageSize];
}
