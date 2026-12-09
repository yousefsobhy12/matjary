import 'package:fpdart/fpdart.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/catalog/domain/entities/catalog_category.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';
import 'package:matjary/features/catalog/domain/repositories/catalog_repository.dart';

/// In-memory catalog, so home cubit and widget tests drive the real
/// screen without a live backend. Tests set the sections, a failure,
/// or a pending future to hold the loading state.
class FakeCatalogRepository implements CatalogRepository {
  new({
    this.configured = true,
    this.categories = const [],
    this.featuredProducts = const [],
    this.newArrivals = const [],
  });

  /// A home with one of everything.
  factory withContent() {
    return FakeCatalogRepository(
      categories: const [sampleCategory],
      featuredProducts: const [sampleFeatured, sampleSecondFeatured],
      newArrivals: const [sampleNewArrival],
    );
  }

  final bool configured;
  List<CatalogCategory> categories;
  List<ProductSummary> featuredProducts;
  List<ProductSummary> newArrivals;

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
