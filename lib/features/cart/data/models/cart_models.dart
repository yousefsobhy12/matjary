import 'package:matjary/features/cart/domain/entities/cart.dart';
import 'package:matjary/features/catalog/data/models/catalog_models.dart';

/// Row parsing for the cart join.
///
/// A `cart_items` row carries its product embedded under
/// `products` (with its images) and its variant, when any,
/// under `product_variants`, so the cart renders from a single
/// request. Rows whose product vanished are skipped: the foreign
/// key cascades on delete, so this only guards a stale read, it
/// never hides a real cart line.
List<CartLine> cartLinesFromRows(
  List<Map<String, dynamic>> rows, {
  required String Function(String storagePath) imageUrlFor,
}) {
  final lines = <CartLine>[];
  for (final row in rows) {
    final product = row['products'];
    if (product is! Map<String, dynamic>) continue;
    try {
      lines.add(cartLineFromRow(row, imageUrlFor: imageUrlFor));
    } on FormatException {
      // One malformed line must not drop the whole cart.
      continue;
    }
  }
  return lines;
}

CartLine cartLineFromRow(
  Map<String, dynamic> row, {
  required String Function(String storagePath) imageUrlFor,
}) {
  final product = productSummaryFromRow(
    row['products'] as Map<String, dynamic>,
    imageUrlFor: imageUrlFor,
  );
  final variant = row['product_variants'];
  final variantRow = variant is Map<String, dynamic> ? variant : null;
  final priceDelta = _delta(variantRow);
  // The delta moves the compare-at price too, so the amount
  // saved stays the same across variants (same rule as the
  // product page).
  final compareAt = product.compareAtPrice;
  final unitPrice = (product.price + priceDelta).clamp(0, double.infinity);
  final unitCompareAt = compareAt == null
      ? null
      : (compareAt + priceDelta).clamp(0, double.infinity);
  return CartLine(
    id: _string(row, 'id'),
    productId: _string(row, 'product_id'),
    quantity: _int(row, 'quantity'),
    product: product,
    unitPrice: unitPrice.toDouble(),
    maxStock: variantRow == null
        ? product.stock
        : _int(variantRow, 'stock'),
    variantId: row['variant_id'] as String?,
    variantLabelAr: _variantLabel(variantRow, isArabic: true),
    variantLabelEn: _variantLabel(variantRow, isArabic: false),
    compareAtPrice:
        unitCompareAt != null && unitCompareAt > unitPrice
        ? unitCompareAt.toDouble()
        : null,
  );
}

/// The variant label: size and color joined, whichever exist.
/// The backend guarantees at least one of them.
String? _variantLabel(
  Map<String, dynamic>? variantRow, {
  required bool isArabic,
}) {
  if (variantRow == null) return null;
  final size = variantRow['size'] as String?;
  final color = isArabic
      ? variantRow['color_ar'] as String?
      : variantRow['color_en'] as String?;
  final parts = [?size, ?color].where((part) => part.isNotEmpty).toList();
  return parts.isEmpty ? null : parts.join(' · ');
}

double _delta(Map<String, dynamic>? variantRow) {
  if (variantRow == null) return 0;
  final delta = variantRow['price_delta'];
  if (delta is num) return delta.toDouble();
  if (delta is String) return double.tryParse(delta) ?? 0;
  return 0;
}

String _string(Map<String, dynamic> row, String key) {
  final value = row[key];
  if (value is String && value.isNotEmpty) return value;
  throw FormatException('Cart row is missing "$key".');
}

int _int(Map<String, dynamic> row, String key) {
  final value = row[key];
  if (value is num) return value.toInt();
  throw FormatException('Cart row is missing "$key".');
}
