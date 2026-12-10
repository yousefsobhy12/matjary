import 'package:flutter_test/flutter_test.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/catalog/domain/entities/catalog_category.dart';
import 'package:matjary/features/catalog/domain/entities/catalog_query.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';
import 'package:matjary/features/catalog/presentation/cubit/catalog_cubit.dart';
import 'package:matjary/features/catalog/presentation/cubit/catalog_state.dart';

import '../../helpers/fake_catalog_repository.dart';

ProductSummary product({
  required String id,
  String categoryId = 'cat-1',
  String nameAr = 'منتج',
  String nameEn = 'Product',
  double price = 100,
  int stock = 5,
  double rating = 4.5,
  DateTime? createdAt,
}) {
  return ProductSummary(
    id: id,
    categoryId: categoryId,
    slug: id,
    nameAr: nameAr,
    nameEn: nameEn,
    price: price,
    stock: stock,
    rating: rating,
    ratingCount: 10,
    isFeatured: false,
    createdAt: createdAt,
  );
}

void main() {
  late FakeCatalogRepository repository;
  late CatalogCubit cubit;

  final shoes = product(
    id: 'p1',
    nameAr: 'حذاء أحمر',
    nameEn: 'Red Shoes',
    price: 300,
    rating: 4.8,
    createdAt: DateTime(2026, 1, 3),
  );
  final hat = product(
    id: 'p2',
    categoryId: 'cat-2',
    nameAr: 'قبعة زرقاء',
    nameEn: 'Blue Hat',
    price: 100,
    stock: 0,
    rating: 4.2,
    createdAt: DateTime(2026, 1, 2),
  );
  final bag = product(
    id: 'p3',
    nameAr: 'شنطة خضراء',
    nameEn: 'Green Bag',
    price: 2000,
    stock: 3,
    rating: 4.6,
    createdAt: DateTime(2026),
  );

  setUp(() {
    repository = FakeCatalogRepository(
      categories: const [
        CatalogCategory(
          id: 'cat-1',
          slug: 'fashion',
          nameAr: 'أزياء',
          nameEn: 'Fashion',
          sortOrder: 1,
        ),
        CatalogCategory(
          id: 'cat-2',
          slug: 'accessories',
          nameAr: 'إكسسوارات',
          nameEn: 'Accessories',
          sortOrder: 2,
        ),
      ],
      products: [shoes, hat, bag],
    );
    cubit = CatalogCubit(repository);
  });

  tearDown(() => cubit.close());

  List<String> ids() => [for (final p in cubit.state.products) p.id];

  test('ensureLoaded loads categories and the first page once', () async {
    await cubit.ensureLoaded();

    expect(cubit.state.status, CatalogStatus.loaded);
    expect(cubit.state.categories, hasLength(2));
    // Newest first.
    expect(ids(), ['p1', 'p2', 'p3']);
    expect(cubit.state.totalCount, 3);
    expect(cubit.state.hasMore, isFalse);

    final calls = repository.fetchCalls;
    await cubit.ensureLoaded();
    expect(repository.fetchCalls, calls);
  });

  test('search matches Arabic and English names', () async {
    await cubit.ensureLoaded();

    await cubit.search('حذاء');
    expect(ids(), ['p1']);

    await cubit.search('hat');
    expect(ids(), ['p2']);

    await cubit.search('nothing-matches-this');
    expect(cubit.state.status, CatalogStatus.empty);
    expect(cubit.state.totalCount, 0);

    await cubit.clearAll();
    expect(cubit.state.status, CatalogStatus.loaded);
    expect(ids(), ['p1', 'p2', 'p3']);
  });

  test('category, sort and filters combine in one query', () async {
    await cubit.ensureLoaded();

    await cubit.selectCategory('cat-2');
    expect(ids(), ['p2']);

    await cubit.selectCategory(null);
    await cubit.setSort(CatalogSort.priceLowToHigh);
    expect(ids(), ['p2', 'p1', 'p3']);

    await cubit.applyFilters(
      minPrice: 150,
      maxPrice: 2500,
      inStockOnly: true,
      minRating: 4.5,
    );
    // Price order kept: shoes (300) before bag (2000); the hat is
    // out of stock, under the price floor and under the rating.
    expect(ids(), ['p1', 'p3']);
    expect(cubit.state.query.activeFilterCount, 3);
  });

  test('loadMore appends pages until the catalog runs out', () async {
    repository.products = [
      for (var i = 0; i < 25; i++)
        product(id: 'p$i', createdAt: DateTime(2026, 1, 1, i)),
    ];
    await cubit.ensureLoaded();
    expect(cubit.state.products, hasLength(20));
    expect(cubit.state.hasMore, isTrue);

    await cubit.loadMore();
    expect(cubit.state.products, hasLength(25));
    expect(cubit.state.hasMore, isFalse);
    // No duplicates across the page boundary.
    expect(ids().toSet(), hasLength(25));

    final calls = repository.fetchCalls;
    await cubit.loadMore();
    expect(repository.fetchCalls, calls);
  });

  test('first load failure is an error state and retry recovers', () async {
    repository.failure = const NetworkFailure();
    await cubit.ensureLoaded();
    expect(cubit.state.status, CatalogStatus.error);
    expect(cubit.state.failure, const NetworkFailure());

    repository.failure = null;
    await cubit.retry();
    expect(cubit.state.status, CatalogStatus.loaded);
    expect(ids(), ['p1', 'p2', 'p3']);
  });

  test('a failed filter change keeps the shown results and query', () async {
    await cubit.ensureLoaded();
    repository.failure = const ServerFailure();

    await cubit.selectCategory('cat-2');

    expect(cubit.state.status, CatalogStatus.loaded);
    expect(ids(), ['p1', 'p2', 'p3']);
    expect(cubit.state.query.categoryId, isNull);
    expect(cubit.state.failure, const ServerFailure());
  });

  test('a failed next page flags the footer retry', () async {
    repository.products = [
      for (var i = 0; i < 25; i++)
        product(id: 'p$i', createdAt: DateTime(2026, 1, 1, i)),
    ];
    await cubit.ensureLoaded();
    repository.failure = const NetworkFailure();

    await cubit.loadMore();

    expect(cubit.state.products, hasLength(20));
    expect(cubit.state.loadMoreFailed, isTrue);
    expect(cubit.state.isLoadingMore, isFalse);
  });
}
