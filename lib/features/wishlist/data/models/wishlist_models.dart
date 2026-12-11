import 'package:matjary/features/catalog/data/models/catalog_models.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';

/// Row parsing for the wishlist join.
///
/// A `wishlist_items` row carries its product embedded under
/// `products`, so the saved list is one request, not one per
/// product. Rows whose product vanished are skipped: the
/// foreign key cascades on delete, so this only guards a stale
/// read, it never hides a real saved product.
List<ProductSummary> wishlistProductsFromRows(
  List<Map<String, dynamic>> rows, {
  required String Function(String storagePath) imageUrlFor,
}) {
  final products = <ProductSummary>[];
  for (final row in rows) {
    final product = row['products'];
    if (product is! Map<String, dynamic>) continue;
    try {
      products.add(productSummaryFromRow(product, imageUrlFor: imageUrlFor));
    } on FormatException {
      // One malformed product must not drop the whole list.
      continue;
    }
  }
  return products;
}
