import 'package:flutter_test/flutter_test.dart';
import 'package:matjary/features/cart/data/models/cart_models.dart';

void main() {
  group('cartLinesFromRows', () {
    Map<String, dynamic> row({
      String id = 'line-1',
      String productId = 'prod-1',
      String? variantId,
      int quantity = 2,
      double price = 55000,
      double? compareAtPrice = 60000,
      int stock = 18,
      Map<String, dynamic>? variant,
    }) {
      return {
        'id': id,
        'product_id': productId,
        'variant_id': variantId,
        'quantity': quantity,
        'products': {
          'id': productId,
          'category_id': 'cat-1',
          'slug': 'iphone-13-pro',
          'name_ar': 'آيفون 13 برو',
          'name_en': 'iPhone 13 Pro',
          'price': price,
          'compare_at_price': compareAtPrice,
          'stock': stock,
          'rating': 4.8,
          'rating_count': 342,
          'is_featured': true,
          'created_at': '2026-12-09T10:00:00Z',
          'product_images': [
            {'storage_path': 'products/iphone-13-pro/1.webp', 'sort_order': 1},
          ],
        },
        'product_variants': variant,
      };
    }

    test('parses a plain line with its product and primary image', () {
      final lines = cartLinesFromRows(
        [row()],
        imageUrlFor: (path) => 'https://cdn.test/$path',
      );

      expect(lines, hasLength(1));
      final line = lines.first;
      expect(line.id, 'line-1');
      expect(line.productId, 'prod-1');
      expect(line.quantity, 2);
      expect(line.hasVariant, isFalse);
      expect(line.unitPrice, 55000);
      expect(line.compareAtPrice, 60000);
      expect(line.maxStock, 18);
      expect(line.lineTotal, 110000);
      expect(line.discountPercent, 8);
      expect(
        line.product.imageUrl,
        'https://cdn.test/products/iphone-13-pro/1.webp',
      );
    });

    test('variant delta moves the price and the compare-at price', () {
      final lines = cartLinesFromRows(
        [
          row(
            variantId: 'var-1',
            variant: {
              'id': 'var-1',
              'sku': 'SKU-1',
              'size': 'M',
              'color_ar': 'أحمر',
              'color_en': 'Red',
              'price_delta': 500,
              'stock': 3,
            },
          ),
        ],
        imageUrlFor: (path) => 'https://cdn.test/$path',
      );

      final line = lines.first;
      expect(line.hasVariant, isTrue);
      expect(line.variantLabelFor(isArabic: true), 'M · أحمر');
      expect(line.variantLabelFor(isArabic: false), 'M · Red');
      expect(line.unitPrice, 55500);
      // The saved amount stays 5,000 across variants.
      expect(line.compareAtPrice, 60500);
      expect(line.maxStock, 3);
    });

    test('a variant delta never pushes the unit price below zero', () {
      final lines = cartLinesFromRows(
        [
          row(
            price: 100,
            compareAtPrice: null,
            variantId: 'var-1',
            variant: {
              'id': 'var-1',
              'sku': 'SKU-1',
              'size': 'S',
              'color_ar': null,
              'color_en': null,
              'price_delta': -500,
              'stock': 2,
            },
          ),
        ],
        imageUrlFor: (path) => 'https://cdn.test/$path',
      );

      expect(lines.first.unitPrice, 0);
      expect(lines.first.compareAtPrice, isNull);
    });

    test('skips a line whose product vanished instead of failing', () {
      final lines = cartLinesFromRows(
        [
          row(),
          {'id': 'line-bad', 'product_id': 'gone', 'quantity': 1},
        ],
        imageUrlFor: (path) => 'https://cdn.test/$path',
      );

      expect(lines, hasLength(1));
      expect(lines.first.id, 'line-1');
    });

    test('skips a malformed line instead of dropping the cart', () {
      final lines = cartLinesFromRows(
        [
          row(),
          row(id: 'line-bad', quantity: 1)
            ..['products'] = {'id': 'prod-1'},
        ],
        imageUrlFor: (path) => 'https://cdn.test/$path',
      );

      expect(lines, hasLength(1));
      expect(lines.first.id, 'line-1');
    });
  });
}
