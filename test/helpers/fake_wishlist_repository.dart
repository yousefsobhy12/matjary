import 'package:fpdart/fpdart.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';
import 'package:matjary/features/wishlist/domain/repositories/wishlist_repository.dart';

import 'fake_catalog_repository.dart';

/// In-memory wishlist, so cubit and widget tests drive the real
/// screens without a live backend. Tests set the saved products,
/// a failure, or a pending future to hold the loading state.
class FakeWishlistRepository implements WishlistRepository {
  new({this.configured = true, List<ProductSummary>? savedProducts})
    : savedProducts = savedProducts ?? const [];

  final bool configured;

  /// The saved products, newest saved first.
  List<ProductSummary> savedProducts;

  /// When set, every call fails with this failure.
  Failure? failure;

  /// When set, calls wait for it before answering, so tests can
  /// observe the loading state.
  Future<void>? gate;

  int addCalls = 0;
  int removeCalls = 0;
  String? lastAddedId;
  String? lastRemovedId;

  static const ProductSummary sampleSaved =
      FakeCatalogRepository.sampleFeatured;
  static const ProductSummary sampleSecondSaved =
      FakeCatalogRepository.sampleSecondFeatured;

  @override
  bool get isConfigured => configured;

  @override
  Future<Either<Failure, List<ProductSummary>>> fetchSavedProducts() async {
    final gate = this.gate;
    if (gate != null) await gate;
    final failure = this.failure;
    if (failure != null) return Left(failure);
    if (!configured) return const Left(ConfigurationFailure());
    return Right(List.of(savedProducts));
  }

  @override
  Future<Either<Failure, Set<String>>> fetchSavedProductIds() async {
    final gate = this.gate;
    if (gate != null) await gate;
    final failure = this.failure;
    if (failure != null) return Left(failure);
    if (!configured) return const Left(ConfigurationFailure());
    return Right({for (final product in savedProducts) product.id});
  }

  @override
  Future<Either<Failure, Unit>> addToWishlist(String productId) async {
    addCalls++;
    lastAddedId = productId;
    final gate = this.gate;
    if (gate != null) await gate;
    final failure = this.failure;
    if (failure != null) return Left(failure);
    if (!configured) return const Left(ConfigurationFailure());
    if (!savedProducts.any((product) => product.id == productId)) {
      // The fake only knows the sample products; an unknown id
      // still saves, so toggle tests need no catalog behind them.
      savedProducts = [
        ...savedProducts,
        _unknownProduct(productId),
      ];
    }
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> removeFromWishlist(String productId) async {
    removeCalls++;
    lastRemovedId = productId;
    final gate = this.gate;
    if (gate != null) await gate;
    final failure = this.failure;
    if (failure != null) return Left(failure);
    if (!configured) return const Left(ConfigurationFailure());
    savedProducts = [
      for (final product in savedProducts)
        if (product.id != productId) product,
    ];
    return const Right(unit);
  }

  ProductSummary _unknownProduct(String productId) {
    return ProductSummary(
      id: productId,
      categoryId: 'cat-1',
      slug: productId,
      nameAr: 'منتج $productId',
      nameEn: 'Product $productId',
      price: 100,
      stock: 1,
      rating: 4,
      ratingCount: 1,
      isFeatured: false,
    );
  }
}
