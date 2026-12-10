import 'package:fpdart/fpdart.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/catalog/domain/entities/catalog_category.dart';
import 'package:matjary/features/catalog/domain/entities/catalog_query.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';
import 'package:matjary/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:matjary/features/catalog/domain/search_normalizer.dart';

/// In-memory catalog, so home cubit and widget tests drive the real
/// screen without a live backend. Tests set the sections, a failure,
/// or a pending future to hold the loading state.
class FakeCatalogRepository implements CatalogRepository {
  new({
    this.configured = true,
    this.categories = const [],
    this.featuredProducts = const [],
    this.newArrivals = const [],
    this.products = const [],
  });

  /// A home with one of everything.
  factory withContent() {
    return FakeCatalogRepository(
      categories: const [sampleCategory],
      featuredProducts: const [sampleFeatured, sampleSecondFeatured],
      newArrivals: const [sampleNewArrival],
      products: const [sampleFeatured, sampleSecondFeatured, sampleNewArrival],
    );
  }

  final bool configured;
  List<CatalogCategory> categories;
  List<ProductSummary> featuredProducts;
  List<ProductSummary> newArrivals;

  /// The whole catalog the paged query filters, sorts and slices,
  /// mirroring the backend rules in memory.
  List<ProductSummary> products;

  /// The last paged query, for tests that drive the catalog.
  CatalogQuery? lastQuery;

  /// When set, every fetch fails with this failure.
  Failure? failure;

  /// When set, fetches wait for it before answering, so tests can
  /// observe the loading state.
  Future<void>? gate;

  int fetchCalls = 0;

  static const sampleCategory = CatalogCategory(
    id: 'cat-1',
    slug: 'electronics',
    nameAr: 'إلكترونيات',
    nameEn: 'Electronics',
    sortOrder: 1,
  );

  static const sampleFeatured = ProductSummary(
    id: 'prod-1',
    categoryId: 'cat-1',
    slug: 'iphone-13-pro',
    nameAr: 'آيفون 13 برو',
    nameEn: 'iPhone 13 Pro',
    price: 55000,
    compareAtPrice: 60000,
    stock: 18,
    rating: 4.8,
    ratingCount: 342,
    isFeatured: true,
  );

  static const sampleSecondFeatured = ProductSummary(
    id: 'prod-3',
    categoryId: 'cat-1',
    slug: 'galaxy-phone',
    nameAr: 'هاتف جالاكسي بشاشة كبيرة وبطارية قوية جدا',
    nameEn: 'Galaxy Phone',
    price: 32000,
    compareAtPrice: 40000,
    stock: 12,
    rating: 4.6,
    ratingCount: 210,
    isFeatured: true,
  );

  static const sampleNewArrival = ProductSummary(
    id: 'prod-2',
    categoryId: 'cat-1',
    slug: 'classic-sun-glasses',
    nameAr: 'نظارة شمس كلاسيك',
    nameEn: 'Classic Sunglasses',
    price: 1000,
    compareAtPrice: 1250,
    stock: 39,
    rating: 4.4,
    ratingCount: 101,
    isFeatured: false,
  );

  @override
  bool get isConfigured => configured;

  @override
  Future<Either<Failure, List<CatalogCategory>>> fetchCategories() {
    return _answer(categories);
  }

  @override
  Future<Either<Failure, List<ProductSummary>>> fetchFeaturedProducts({
    int limit = 10,
  }) {
    return _answer(featuredProducts.take(limit).toList());
  }

  @override
  Future<Either<Failure, List<ProductSummary>>> fetchNewArrivals({
    int limit = 12,
  }) {
    return _answer(newArrivals.take(limit).toList());
  }

  @override
  Future<Either<Failure, ProductPage>> fetchProducts(CatalogQuery query) {
    lastQuery = query;
    final term = normalizeSearchText(query.searchText.trim());
    final matches = products.where((product) {
      if (term.isNotEmpty &&
          !normalizeSearchText(product.nameAr).contains(term) &&
          !normalizeSearchText(product.nameEn).contains(term)) {
        return false;
      }
      if (query.categoryId != null && product.categoryId != query.categoryId) {
        return false;
      }
      if (query.minPrice != null && product.price < query.minPrice!) {
        return false;
      }
      if (query.maxPrice != null && product.price > query.maxPrice!) {
        return false;
      }
      if (query.inStockOnly && product.isOutOfStock) return false;
      if (query.minRating != null && product.rating < query.minRating!) {
        return false;
      }
      return true;
    }).toList();

    int byId(ProductSummary a, ProductSummary b) => a.id.compareTo(b.id);
    matches.sort((a, b) {
      final primary = switch (query.sort) {
        CatalogSort.newest => (b.createdAt ?? DateTime(0)).compareTo(
          a.createdAt ?? DateTime(0),
        ),
        CatalogSort.priceLowToHigh => a.price.compareTo(b.price),
        CatalogSort.priceHighToLow => b.price.compareTo(a.price),
        CatalogSort.topRated => b.rating.compareTo(a.rating),
      };
      return primary != 0 ? primary : byId(a, b);
    });

    final from = query.page * query.pageSize;
    final pageProducts = from >= matches.length
        ? <ProductSummary>[]
        : matches.skip(from).take(query.pageSize).toList();
    return _answer(
      ProductPage(
        products: pageProducts,
        totalCount: matches.length,
        page: query.page,
        pageSize: query.pageSize,
      ),
    );
  }

  Future<Either<Failure, T>> _answer<T>(T value) async {
    fetchCalls++;
    final gate = this.gate;
    if (gate != null) await gate;
    final failure = this.failure;
    if (failure != null) return Left(failure);
    if (!configured) return const Left(ConfigurationFailure());
    return Right(value);
  }
}
