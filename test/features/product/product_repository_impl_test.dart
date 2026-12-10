import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/product/data/datasources/product_remote_data_source.dart';
import 'package:matjary/features/product/data/models/product_models.dart';
import 'package:matjary/features/product/data/repositories/product_repository_impl.dart';
import 'package:matjary/features/product/domain/entities/product_details.dart';

class _FakeDataSource implements ProductRemoteDataSource {
  Object? error;
  String? lastProductId;

  @override
  Future<ProductDetails> fetchProductDetails(String productId) async {
    lastProductId = productId;
    final error = this.error;
    // The stub rethrows whatever backend error the test set.
    // ignore: only_throw_errors
    if (error != null) throw error;
    return sampleDetails;
  }
}

const sampleDetails = ProductDetails(
  id: 'prod-10',
  categoryId: 'cat-2',
  slug: 'man-plaid-shirt',
  nameAr: 'قميص رجالي كاروهات',
  nameEn: 'Men Plaid Shirt',
  descriptionAr: 'قميص كاروهات كاجوال.',
  descriptionEn: 'A casual plaid shirt.',
  price: 850,
  compareAtPrice: 1100,
  stock: 28,
  rating: 4.4,
  ratingCount: 132,
  isFeatured: false,
  imageUrls: ['https://example.com/1.webp'],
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

void main() {
  group('ProductRepositoryImpl', () {
    test('without a data source reports a configuration failure', () async {
      final repository = ProductRepositoryImpl(null);

      expect(repository.isConfigured, isFalse);
      final result = await repository.fetchProductDetails('prod-10');
      expect(
        result.fold((failure) => failure, (_) => null),
        const ConfigurationFailure(),
      );
    });

    test('passes the product id through to the data source', () async {
      final dataSource = _FakeDataSource();
      final repository = ProductRepositoryImpl(dataSource);

      final result = await repository.fetchProductDetails('prod-10');

      expect(dataSource.lastProductId, 'prod-10');
      expect(result.fold((_) => null, (details) => details), sampleDetails);
    });

    test('maps a missing product to NotFoundFailure', () async {
      final dataSource = _FakeDataSource()
        ..error = const ProductNotFoundException('gone');
      final repository = ProductRepositoryImpl(dataSource);

      final result = await repository.fetchProductDetails('gone');

      expect(
        result.fold((failure) => failure, (_) => null),
        const NotFoundFailure(),
      );
    });

    test('maps backend errors to typed failures', () async {
      final dataSource = _FakeDataSource()
        ..error = const SocketException('no route');
      final repository = ProductRepositoryImpl(dataSource);

      final result = await repository.fetchProductDetails('prod-10');

      expect(
        result.fold((failure) => failure, (_) => null),
        const NetworkFailure(),
      );
    });
  });

  group('productDetailsFromRow', () {
    Map<String, dynamic> row() => {
      'id': 'prod-10',
      'category_id': 'cat-2',
      'slug': 'man-plaid-shirt',
      'name_ar': 'قميص رجالي كاروهات',
      'name_en': 'Men Plaid Shirt',
      'description_ar': 'قميص كاروهات كاجوال.',
      'description_en': 'A casual plaid shirt.',
      'price': 850,
      'compare_at_price': '1100.00',
      'stock': 28,
      'rating': 4.4,
      'rating_count': 132,
      'is_featured': false,
      'categories': {'name_ar': 'أزياء', 'name_en': 'Fashion'},
      'product_images': [
        {'storage_path': 'products/shirt/3.webp', 'sort_order': 3},
        {'storage_path': 'products/shirt/1.webp', 'sort_order': 1},
        {'storage_path': '', 'sort_order': 2},
      ],
      'product_variants': [
        {
          'id': 'var-s',
          'sku': 'MAT-010-S',
          'size': 'S',
          'color_ar': 'متعدد الألوان',
          'color_en': 'Multicolor',
          'price_delta': 0,
          'stock': 6,
          'is_active': true,
        },
        {
          'id': 'var-retired',
          'sku': 'MAT-010-XXL',
          'size': 'XXL',
          'color_ar': null,
          'color_en': null,
          'price_delta': 100,
          'stock': 9,
          'is_active': false,
        },
      ],
    };

    test('orders the gallery by sort_order and resolves URLs', () {
      final details = productDetailsFromRow(
        row(),
        imageUrlFor: (path) => 'https://cdn.example.com/$path',
      );

      expect(details.imageUrls, [
        'https://cdn.example.com/products/shirt/1.webp',
        'https://cdn.example.com/products/shirt/3.webp',
      ]);
      expect(details.categoryNameEn, 'Fashion');
      expect(details.compareAtPrice, 1100);
    });

    test('drops inactive variants', () {
      final details = productDetailsFromRow(row(), imageUrlFor: (path) => path);

      expect(details.variants.map((variant) => variant.sku), ['MAT-010-S']);
    });

    test('a malformed row throws a FormatException', () {
      final broken = row()..remove('price');

      expect(
        () => productDetailsFromRow(broken, imageUrlFor: (path) => path),
        throwsFormatException,
      );
    });
  });

  group('ProductDetails variant math', () {
    test('default variant is the first available one', () {
      expect(sampleDetails.defaultVariant?.sku, 'MAT-010-XL');
    });

    test('variant delta moves price and compare-at together', () {
      final xl = sampleDetails.variants.last;

      expect(sampleDetails.priceFor(xl), 900);
      expect(sampleDetails.compareAtPriceFor(xl), 1150);
      expect(sampleDetails.discountPercentFor(xl), 22);
      expect(sampleDetails.stockFor(xl), 4);
      expect(sampleDetails.isAvailableFor(xl), isTrue);
    });

    test('a zero-stock variant is unavailable', () {
      final small = sampleDetails.variants.first;

      expect(small.isAvailable, isFalse);
      expect(sampleDetails.isAvailableFor(small), isFalse);
      expect(small.labelFor(isArabic: false), 'S · Multicolor');
      expect(small.labelFor(isArabic: true), 'S · متعدد الألوان');
    });

    test('all variants out of stock means unavailable overall', () {
      const soldOut = ProductDetails(
        id: 'prod-1',
        categoryId: 'cat-1',
        slug: 'gone',
        nameAr: 'منتج',
        nameEn: 'Gone',
        descriptionAr: '',
        descriptionEn: '',
        price: 100,
        stock: 0,
        rating: 0,
        ratingCount: 0,
        isFeatured: false,
        variants: [
          ProductVariant(
            id: 'var-1',
            sku: 'SKU-1',
            size: 'M',
            priceDelta: 0,
            stock: 0,
          ),
        ],
      );

      expect(soldOut.defaultVariant, isNull);
      expect(soldOut.isAvailableFor(null), isFalse);
    });
  });
}
