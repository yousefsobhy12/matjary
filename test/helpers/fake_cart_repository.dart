import 'package:fpdart/fpdart.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/cart/domain/entities/cart.dart';
import 'package:matjary/features/cart/domain/repositories/cart_repository.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';

import 'fake_catalog_repository.dart';

/// In-memory cart, so cubit and widget tests drive the real
/// screens without a live backend. Tests set the lines, a
/// failure, or a pending future to hold the loading state.
///
/// Promo rules mirror the seeded codes: WELCOME10 is 10% off a
/// 500+ subtotal (capped at 200), SAVE100 is 100 off a 1,000+
/// subtotal; anything else is invalid.
class FakeCartRepository implements CartRepository {
  new({
    this.configured = true,
    List<CartLine>? lines,
    this.failure,
    this.gate,
  }) : lines = lines ?? const [];

  final bool configured;

  /// The cart lines, newest added first.
  List<CartLine> lines;

  /// When set, every call fails with this failure.
  Failure? failure;

  /// When set, calls wait for it before answering, so tests can
  /// observe the loading state.
  Future<void>? gate;

  int addCalls = 0;
  int updateCalls = 0;
  int removeCalls = 0;
  String? lastAddedProductId;
  String? lastAddedVariantId;
  String? lastUpdatedLineId;
  int? lastUpdatedQuantity;
  String? lastRemovedLineId;
  String? lastValidatedCode;
  double? lastValidatedSubtotal;

  static final sampleLine = CartLine(
    id: 'line-1',
    productId: FakeCatalogRepository.sampleFeatured.id,
    quantity: 1,
    product: FakeCatalogRepository.sampleFeatured,
    unitPrice: FakeCatalogRepository.sampleFeatured.price,
    maxStock: FakeCatalogRepository.sampleFeatured.stock,
    compareAtPrice: FakeCatalogRepository.sampleFeatured.compareAtPrice,
  );

  static final sampleSecondLine = CartLine(
    id: 'line-2',
    productId: FakeCatalogRepository.sampleSecondFeatured.id,
    quantity: 2,
    product: FakeCatalogRepository.sampleSecondFeatured,
    unitPrice: FakeCatalogRepository.sampleSecondFeatured.price,
    maxStock: FakeCatalogRepository.sampleSecondFeatured.stock,
    compareAtPrice:
        FakeCatalogRepository.sampleSecondFeatured.compareAtPrice,
  );

  @override
  bool get isConfigured => configured;

  @override
  Future<Either<Failure, List<CartLine>>> fetchCart() async {
    final gate = this.gate;
    if (gate != null) await gate;
    final failure = this.failure;
    if (failure != null) return Left(failure);
    if (!configured) return const Left(ConfigurationFailure());
    return Right(List.of(lines));
  }

  @override
  Future<Either<Failure, Unit>> addToCart(
    String productId, {
    String? variantId,
    int quantity = 1,
  }) async {
    addCalls++;
    lastAddedProductId = productId;
    lastAddedVariantId = variantId;
    final gate = this.gate;
    if (gate != null) await gate;
    final failure = this.failure;
    if (failure != null) return Left(failure);
    if (!configured) return const Left(ConfigurationFailure());
    final index = lines.indexWhere(
      (line) =>
          line.productId == productId && line.variantId == variantId,
    );
    if (index >= 0) {
      final line = lines[index];
      final updated = List.of(lines);
      updated[index] = line.copyWith(
        quantity: line.quantity + quantity,
      );
      lines = updated;
      return const Right(unit);
    }
    // The fake only knows the sample products; an unknown id
    // still adds, so buy-bar tests need no catalog behind them.
    final known = [
      FakeCatalogRepository.sampleFeatured,
      FakeCatalogRepository.sampleSecondFeatured,
      FakeCatalogRepository.sampleNewArrival,
    ].where((product) => product.id == productId).toList();
    final product = known.isNotEmpty
        ? known.first
        : ProductSummary(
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
    lines = [
      CartLine(
        id: 'line-$productId-${variantId ?? 'none'}',
        productId: productId,
        quantity: quantity,
        product: product,
        unitPrice: product.price,
        maxStock: product.stock,
        variantId: variantId,
        compareAtPrice: product.compareAtPrice,
      ),
      ...lines,
    ];
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> updateQuantity(
    String lineId,
    int quantity,
  ) async {
    updateCalls++;
    lastUpdatedLineId = lineId;
    lastUpdatedQuantity = quantity;
    final gate = this.gate;
    if (gate != null) await gate;
    final failure = this.failure;
    if (failure != null) return Left(failure);
    if (!configured) return const Left(ConfigurationFailure());
    if (quantity <= 0) {
      lines = [
        for (final line in lines)
          if (line.id != lineId) line,
      ];
      return const Right(unit);
    }
    lines = [
      for (final line in lines)
        if (line.id == lineId) line.copyWith(quantity: quantity) else line,
    ];
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> removeFromCart(String lineId) async {
    removeCalls++;
    lastRemovedLineId = lineId;
    final gate = this.gate;
    if (gate != null) await gate;
    final failure = this.failure;
    if (failure != null) return Left(failure);
    if (!configured) return const Left(ConfigurationFailure());
    lines = [
      for (final line in lines)
        if (line.id != lineId) line,
    ];
    return const Right(unit);
  }

  @override
  Future<Either<Failure, PromoValidation>> validatePromo(
    String code,
    double subtotal,
  ) async {
    lastValidatedCode = code;
    lastValidatedSubtotal = subtotal;
    final gate = this.gate;
    if (gate != null) await gate;
    final failure = this.failure;
    if (failure != null) return Left(failure);
    if (!configured) return const Left(ConfigurationFailure());
    final normalized = code.trim().toUpperCase();
    if (normalized == 'WELCOME10' && subtotal >= 500) {
      final discount = (subtotal * 0.10).clamp(0, 200).toDouble();
      return Right(
        PromoValidation(
          code: normalized,
          discountAmount: discount,
          isValid: true,
        ),
      );
    }
    if (normalized == 'SAVE100' && subtotal >= 1000) {
      return Right(
        PromoValidation(
          code: normalized,
          discountAmount: 100,
          isValid: true,
        ),
      );
    }
    return Right(PromoValidation(code: normalized, discountAmount: 0, isValid: false));
  }
}
