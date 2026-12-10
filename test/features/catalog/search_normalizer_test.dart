import 'package:flutter_test/flutter_test.dart';
import 'package:matjary/features/catalog/domain/entities/catalog_query.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';
import 'package:matjary/features/catalog/domain/search_normalizer.dart';

import '../../helpers/fake_catalog_repository.dart';

void main() {
  group('normalizeSearchText', () {
    test('unifies hamza and madda alef forms', () {
      expect(normalizeSearchText('أيفون'), 'ايفون');
      expect(normalizeSearchText('إيفون'), 'ايفون');
      expect(normalizeSearchText('آيفون'), 'ايفون');
      expect(normalizeSearchText('ٱيفون'), 'ايفون');
    });

    test('unifies ya, ta marbuta, waw and ya hamza forms', () {
      expect(normalizeSearchText('موسى'), 'موسي');
      expect(normalizeSearchText('ساعة'), 'ساعه');
      expect(normalizeSearchText('مؤمن'), 'مومن');
      expect(normalizeSearchText('سائل'), 'سايل');
    });

    test('drops diacritics and tatweel', () {
      expect(normalizeSearchText('سَاعَة'), 'ساعه');
      expect(normalizeSearchText('ســاعة'), 'ساعه');
    });

    test('converts Arabic-Indic digits and lowercases Latin', () {
      expect(normalizeSearchText('آيفون ١٣'), 'ايفون 13');
      expect(normalizeSearchText('iPhone'), 'iphone');
    });
  });

  test('catalog search matches across Arabic letter variants', () async {
    const iphone = ProductSummary(
      id: 'p-iphone',
      categoryId: 'cat-1',
      slug: 'iphone-13-pro',
      nameAr: 'آيفون 13 برو',
      nameEn: 'iPhone 13 Pro',
      price: 45000,
      stock: 5,
      rating: 4.8,
      ratingCount: 120,
      isFeatured: true,
    );
    final repository = FakeCatalogRepository(products: const [iphone]);

    for (final term in ['ايفون', 'أيفون', 'آيفون', 'ايفون ١٣']) {
      final result = await repository.fetchProducts(
        CatalogQuery(searchText: term),
      );
      final page = result.getOrElse((_) => throw StateError('fetch failed'));
      expect(page.totalCount, 1, reason: 'searching "$term"');
    }
  });
}
