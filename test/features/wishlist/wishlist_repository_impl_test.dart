import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';
import 'package:matjary/features/wishlist/data/datasources/wishlist_remote_data_source.dart';
import 'package:matjary/features/wishlist/data/models/wishlist_models.dart';
import 'package:matjary/features/wishlist/data/repositories/wishlist_repository_impl.dart';

void main() {
  group('wishlistProductsFromRows', () {
    String imageUrlFor(String path) => 'https://cdn.example.com/$path';

    test('parses the embedded product and picks the primary image', () {
      final products = wishlistProductsFromRows(<Map<String, dynamic>>[
        {
          'product_id': 'prod-1',
          'created_at': '2026-12-01T10:00:00Z',
          'products': {
            'id': 'prod-1',
            'category_id': 'cat-1',
            'slug': 'iphone-13-pro',
            'name_ar': 'آيفون 13 برو',
            'name_en': 'iPhone 13 Pro',
            'price': 55000,
            'compare_at_price': 60000,
            'stock': 18,
            'rating': 4.8,
            'rating_count': 342,
            'is_featured': true,
            'created_at': '2026-01-03T00:00:00Z',
            'product_images': [
              {'storage_path': 'products/iphone/2.webp', 'sort_order': 2},
              {'storage_path': 'products/iphone/1.webp', 'sort_order': 1},
            ],
          },
        },
      ], imageUrlFor: imageUrlFor);

      expect(products, hasLength(1));
      expect(products.first.nameEn, 'iPhone 13 Pro');
      expect(products.first.discountPercent, 8);
      expect(
        products.first.imageUrl,
        'https://cdn.example.com/products/iphone/1.webp',
      );
    });

    test('skips rows whose product vanished or is malformed', () {
      final products = wishlistProductsFromRows(<Map<String, dynamic>>[
        {'product_id': 'prod-gone', 'products': null},
        {
          'product_id': 'prod-bad',
          'products': {'id': 'prod-bad'},
        },
        {
          'product_id': 'prod-1',
          'products': {
            'id': 'prod-1',
            'category_id': 'cat-1',
            'slug': 'iphone-13-pro',
            'name_ar': 'آيفون 13 برو',
            'name_en': 'iPhone 13 Pro',
            'price': 55000,
            'stock': 18,
            'rating': 4.8,
            'rating_count': 342,
            'is_featured': true,
            'product_images': <Map<String, dynamic>>[],
          },
        },
      ], imageUrlFor: imageUrlFor);

      expect(products.map((product) => product.id), ['prod-1']);
      expect(products.first.imageUrl, isNull);
    });
  });

  group('WishlistRepositoryImpl', () {
    test('returns the saved products from the data source', () async {
      final repository = WishlistRepositoryImpl(
        FakeWishlistDataSource(savedIds: {'prod-1'}),
      );

      final result = await repository.fetchSavedProductIds();

      expect(
        (result as Right<Failure, Set<String>>).value,
        <String>{'prod-1'},
      );
    });

    test('maps a missing session to SessionExpiredFailure', () async {
      final repository = WishlistRepositoryImpl(
        FakeWishlistDataSource(signedIn: false),
      );

      final result = await repository.addToWishlist('prod-1');

      expect(result, const Left<Failure, Unit>(SessionExpiredFailure()));
    });

    test('reports ConfigurationFailure without a data source', () async {
      final repository = WishlistRepositoryImpl(null);

      expect(repository.isConfigured, isFalse);
      expect(
        await repository.fetchSavedProducts(),
        const Left<Failure, List<ProductSummary>>(ConfigurationFailure()),
      );
      expect(
        await repository.removeFromWishlist('prod-1'),
        const Left<Failure, Unit>(ConfigurationFailure()),
      );
    });
  });
}

class FakeWishlistDataSource implements WishlistRemoteDataSource {
  new({this.signedIn = true, this.savedIds = const {}});

  final bool signedIn;
  final Set<String> savedIds;

  @override
  Future<List<ProductSummary>> fetchSavedProducts() async {
    throw UnimplementedError();
  }

  @override
  Future<Set<String>> fetchSavedProductIds() async => savedIds;

  @override
  Future<void> addToWishlist(String productId) async {
    if (!signedIn) throw const WishlistNotSignedInException();
  }

  @override
  Future<void> removeFromWishlist(String productId) async {
    if (!signedIn) throw const WishlistNotSignedInException();
  }
}
