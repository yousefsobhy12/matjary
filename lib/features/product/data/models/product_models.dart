import 'package:matjary/features/product/domain/entities/product_details.dart';

/// Row parsing for the product-details query.
///
/// Kept apart from the Supabase data source so the parsing rules
/// (gallery order, inactive variants, malformed rows) are unit
/// tested without a live backend. A malformed row throws a
/// [FormatException], which the repository maps to a typed failure
/// instead of showing raw backend data.
///
/// [imageUrlFor] resolves a storage path (`products/<slug>/1.webp`)
/// to its public URL; the domain entities only ever carry URLs.
ProductDetails productDetailsFromRow(
  Map<String, dynamic> row, {
  required String Function(String storagePath) imageUrlFor,
}) {
  final compareAt = row['compare_at_price'];
  final category = row['categories'];
  final categoryRow = category is Map
      ? Map<String, dynamic>.from(category)
      : null;
  return ProductDetails(
    id: _string(row, 'id'),
    categoryId: _string(row, 'category_id'),
    slug: _string(row, 'slug'),
    nameAr: _string(row, 'name_ar'),
    nameEn: _string(row, 'name_en'),
    descriptionAr: _string(row, 'description_ar', allowEmpty: true),
    descriptionEn: _string(row, 'description_en', allowEmpty: true),
    price: _double(row, 'price'),
    compareAtPrice: compareAt == null
        ? null
        : _toDouble(compareAt, 'compare_at_price'),
    stock: _int(row, 'stock'),
    rating: _double(row, 'rating'),
    ratingCount: _int(row, 'rating_count'),
    isFeatured: row['is_featured'] == true,
    categoryNameAr: categoryRow?['name_ar'] as String?,
    categoryNameEn: categoryRow?['name_en'] as String?,
    imageUrls: _galleryUrls(row['product_images'], imageUrlFor),
    variants: _variants(row['product_variants']),
  );
}

/// Gallery URLs in `sort_order`, whatever order the backend
/// returned the embedded rows in. Rows without a usable path are
/// skipped rather than breaking the whole page.
List<String> _galleryUrls(
  Object? images,
  String Function(String storagePath) imageUrlFor,
) {
  if (images is! List) return const [];
  final rows = <Map<String, dynamic>>[
    for (final image in images)
      if (image is Map) Map<String, dynamic>.from(image),
  ]..sort((a, b) => _sortOrder(a).compareTo(_sortOrder(b)));
  return [
    for (final row in rows)
      if (row['storage_path'] case final String path when path.isNotEmpty)
        imageUrlFor(path),
  ];
}

int _sortOrder(Map<String, dynamic> row) {
  final order = row['sort_order'];
  return order is num ? order.toInt() : 1 << 62;
}

/// Active variants only, in the order the backend returned them
/// (the query orders by creation, which is the seed's size order).
/// Inactive rows are filtered here as well as in RLS, so a policy
/// change cannot leak a retired variant into the picker.
List<ProductVariant> _variants(Object? variants) {
  if (variants is! List) return const [];
  return [
    for (final variant in variants)
      if (variant is Map)
        if (Map<String, dynamic>.from(variant) case final row
            when row['is_active'] != false)
          ProductVariant(
            id: _string(row, 'id'),
            sku: _string(row, 'sku'),
            size: row['size'] as String?,
            colorAr: row['color_ar'] as String?,
            colorEn: row['color_en'] as String?,
            priceDelta: _double(row, 'price_delta'),
            stock: _int(row, 'stock'),
          ),
  ];
}

String _string(
  Map<String, dynamic> row,
  String key, {
  bool allowEmpty = false,
}) {
  final value = row[key];
  if (value is String && (allowEmpty || value.isNotEmpty)) return value;
  throw FormatException('Product row is missing "$key".');
}

int _int(Map<String, dynamic> row, String key) {
  final value = row[key];
  if (value is num) return value.toInt();
  throw FormatException('Product row is missing "$key".');
}

double _double(Map<String, dynamic> row, String key) =>
    _toDouble(row[key], key);

/// Postgres `numeric` columns arrive as JSON numbers, but accept a
/// numeric string too so a backend serialization change cannot
/// break the details screen.
double _toDouble(Object? value, String key) {
  if (value is num) return value.toDouble();
  if (value is String) {
    final parsed = double.tryParse(value);
    if (parsed != null) return parsed;
  }
  throw FormatException('Product row has an invalid "$key".');
}
