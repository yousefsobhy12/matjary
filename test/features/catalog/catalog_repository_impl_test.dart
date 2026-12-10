import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/catalog/data/datasources/catalog_remote_data_source.dart';
import 'package:matjary/features/catalog/data/models/catalog_models.dart';
import 'package:matjary/features/catalog/data/repositories/catalog_repository_impl.dart';
import 'package:matjary/features/catalog/domain/entities/catalog_category.dart';
import 'package:matjary/features/catalog/domain/entities/catalog_query.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

class _FakeDataSource implements CatalogRemoteDataSource {
  Object? error;
  int? lastFeaturedLimit;
  int? lastNewArrivalsLimit;
  CatalogQuery? lastQuery;

  void _maybeThrow() {
    final error = this.error;
    // The stub rethrows whatever backend error the test set.
    // ignore: only_throw_errors
    if (error != null) throw error;
  }

  @override
  Future<List<CatalogCategory>> fetchCategories() async {
    _maybeThrow();
    return const [
      CatalogCategory(
        id: 'cat-1',
        slug: 'electronics',
        nameAr: 'إلكترونيات',
        nameEn: 'Electronics',
        sortOrder: 1,
      ),
    ];
  }

  @override
  Future<List<ProductSummary>> fetchFeaturedProducts({
    required int limit,
  }) async {
    lastFeaturedLimit = limit;
    _maybeThrow();
    return const [];
  }

  @override
  Future<List<ProductSummary>> fetchNewArrivals({required int limit}) async {
    lastNewArrivalsLimit = limit;
    _maybeThrow();
    return const [];
  }

  @override
  Future<ProductPage> fetchProducts(CatalogQuery query) async {
    lastQuery = query;
    _maybeThrow();
    return ProductPage(
      products: const [],
      totalCount: 55,
      page: query.page,
      pageSize: query.pageSize,
    );
  }
}

void main() {
  group('CatalogRepositoryImpl', () {
    test('without a data source reports a configuration failure', () async {
      final repository = CatalogRepositoryImpl(null);

      expect(repository.isConfigured, isFalse);
      final result = await repository.fetchCategories();
      expect(
        result.fold((failure) => failure, (_) => null),
        const ConfigurationFailure(),
      );
    });

    test('passes limits through to the data source', () async {
      final dataSource = _FakeDataSource();
      final repository = CatalogRepositoryImpl(dataSource);

      await repository.fetchFeaturedProducts(limit: 6);
      await repository.fetchNewArrivals(limit: 8);

      expect(dataSource.lastFeaturedLimit, 6);
      expect(dataSource.lastNewArrivalsLimit, 8);
    });

    test('passes the catalog query through to the data source', () async {
      final dataSource = _FakeDataSource();
      final repository = CatalogRepositoryImpl(dataSource);
      const query = CatalogQuery(
        searchText: 'iphone',
        categoryId: 'cat-1',
        minPrice: 500,
        maxPrice: 2000,
        inStockOnly: true,
        minRating: 4.5,
        sort: CatalogSort.priceLowToHigh,
        page: 2,
      );

      final result = await repository.fetchProducts(query);

      expect(dataSource.lastQuery, query);
      final page = result.fold((_) => null, (page) => page);
      expect(page?.totalCount, 55);
      expect(page?.hasMore, isFalse);
    });

    test('query copyWith clears nullable filters', () {
      const query = CatalogQuery(
        categoryId: 'cat-1',
        minPrice: 500,
        minRating: 4.5,
      );

      final cleared = query.copyWith(
        categoryId: null,
        minPrice: null,
        minRating: null,
      );

      expect(cleared.categoryId, isNull);
      expect(cleared.minPrice, isNull);
      expect(cleared.minRating, isNull);
      expect(query.activeFilterCount, 2);
      expect(cleared.isDefault, isTrue);
    });

    test('maps backend errors to typed failures', () async {
      final dataSource = _FakeDataSource();
      final repository = CatalogRepositoryImpl(dataSource);

      dataSource.error = const SocketException('no route');
      var result = await repository.fetchCategories();
      expect(
        result.fold((failure) => failure, (_) => null),
        const NetworkFailure(),
      );

      dataSource.error = const supabase.PostgrestException(
        message: 'permission denied',
      );
      result = await repository.fetchCategories();
      expect(
        result.fold((failure) => failure, (_) => null),
        const ServerFailure(),
      );

      dataSource.error = StateError('boom');
      result = await repository.fetchCategories();
      expect(
        result.fold((failure) => failure, (_) => null),
        const UnexpectedFailure(),
      );
    });
  });

  group('catalog row parsing', () {
    String urlFor(String path) => 'https://example.test/$path';

    test('category row resolves its image path to a URL', () {
      final category = categoryFromRow({
        'id': 'cat-1',
        'slug': 'electronics',
        'name_ar': 'إلكترونيات',
        'name_en': 'Electronics',
        'image_path': 'categories/electronics.webp',
        'sort_order': 1,
      }, imageUrlFor: urlFor);

      expect(
        category.imageUrl,
        'https://example.test/categories/electronics.webp',
      );
      expect(category.nameFor(isArabic: true), 'إلكترونيات');
      expect(category.nameFor(isArabic: false), 'Electronics');
    });

    test('product row picks the lowest sort_order image as primary', () {
      final product = productSummaryFromRow({
        'id': 'prod-1',
        'category_id': 'cat-1',
        'slug': 'iphone-13-pro',
        'name_ar': 'آيفون 13 برو',
        'name_en': 'iPhone 13 Pro',
        'price': 55000,
        'compare_at_price': '60000.00',
        'stock': 18,
        'rating': 4.8,
        'rating_count': 342,
        'is_featured': true,
        'created_at': '2026-12-09T18:12:51.664968+00:00',
        'product_images': [
          {'storage_path': 'products/iphone-13-pro/2.webp', 'sort_order': 2},
          {'storage_path': 'products/iphone-13-pro/1.webp', 'sort_order': 1},
        ],
      }, imageUrlFor: urlFor);

      expect(
        product.imageUrl,
        'https://example.test/products/iphone-13-pro/1.webp',
      );
      expect(product.price, 55000);
      expect(product.compareAtPrice, 60000);
      expect(product.discountPercent, 8);
      expect(product.isOutOfStock, isFalse);
    });

    test('product without images or discount parses cleanly', () {
      final product = productSummaryFromRow({
        'id': 'prod-2',
        'category_id': 'cat-1',
        'slug': 'realme-c35',
        'name_ar': 'ريلمي C35',
        'name_en': 'Realme C35',
        'price': 7500.5,
        'compare_at_price': null,
        'stock': 0,
        'rating': 4,
        'rating_count': 156,
        'is_featured': false,
        'created_at': null,
        'product_images': <Map<String, dynamic>>[],
      }, imageUrlFor: urlFor);

      expect(product.imageUrl, isNull);
      expect(product.discountPercent, isNull);
      expect(product.isOutOfStock, isTrue);
    });

    test('malformed row throws instead of leaking raw data', () {
      expect(
        () => productSummaryFromRow({'id': 'prod-3'}, imageUrlFor: urlFor),
        throwsFormatException,
      );
    });
  });
}
