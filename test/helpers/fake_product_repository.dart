import 'package:fpdart/fpdart.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/product/domain/entities/product_details.dart';
import 'package:matjary/features/product/domain/repositories/product_repository.dart';

/// In-memory product details, so cubit and widget tests drive the
/// real screen without a live backend. Tests set the details, a
/// failure, or a pending future to hold the loading state.
class FakeProductRepository implements ProductRepository {
  new({this.configured = true, this.details = sampleDetails});

  final bool configured;
  ProductDetails details;

  /// When set, every fetch fails with this failure.
  Failure? failure;

  /// When set, fetches wait for it before answering, so tests can
  /// observe the loading state.
  Future<void>? gate;

  String? lastProductId;
  int fetchCalls = 0;

  /// A shirt with a sold-out size and a pricier XL, like the seed.
  static const sampleDetails = ProductDetails(
    id: 'prod-1',
    categoryId: 'cat-1',
    slug: 'man-plaid-shirt',
    nameAr: 'قميص رجالي كاروهات',
    nameEn: 'Men Plaid Shirt',
    descriptionAr: 'قميص كاروهات كاجوال بقصّة مريحة.',
    descriptionEn: 'A casual plaid shirt with a comfortable fit.',
    price: 850,
    compareAtPrice: 1100,
    stock: 28,
    rating: 4.4,
    ratingCount: 132,
    isFeatured: false,
    categoryNameAr: 'إلكترونيات',
    categoryNameEn: 'Electronics',
    imageUrls: [
      'https://example.com/shirt-1.webp',
      'https://example.com/shirt-2.webp',
      'https://example.com/shirt-3.webp',
    ],
    variants: [
      ProductVariant(
        id: 'var-s',
        sku: 'MAT-010-S',
        size: 'S',
        colorAr: 'متعدد الألوان',
        colorEn: 'Multicolor',
        priceDelta: 0,
        stock: 0,
      ),
      ProductVariant(
        id: 'var-m',
        sku: 'MAT-010-M',
        size: 'M',
        colorAr: 'متعدد الألوان',
        colorEn: 'Multicolor',
        priceDelta: 0,
        stock: 10,
      ),
      ProductVariant(
        id: 'var-xl',
        sku: 'MAT-010-XL',
        size: 'XL',
        colorAr: 'متعدد الألوان',
        colorEn: 'Multicolor',
        priceDelta: 50,
        stock: 4,
      ),
    ],
  );

  @override
  bool get isConfigured => configured;

  @override
  Future<Either<Failure, ProductDetails>> fetchProductDetails(
    String productId,
  ) async {
    fetchCalls++;
    lastProductId = productId;
    final gate = this.gate;
    if (gate != null) await gate;
    final failure = this.failure;
    if (failure != null) return Left(failure);
    if (!configured) return const Left(ConfigurationFailure());
    return Right(details);
  }
}
