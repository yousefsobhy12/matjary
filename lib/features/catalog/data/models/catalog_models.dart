import 'package:matjary/features/catalog/domain/entities/catalog_category.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';

/// Row parsing for the catalog tables.
///
/// Kept apart from the Supabase data source so the parsing rules
/// (numeric prices, primary-image choice, malformed rows) are unit
/// tested without a live backend. A malformed row throws a
/// [FormatException], which the repository maps to a typed failure
/// instead of showing raw backend data.
///
/// [imageUrlFor] resolves a storage path (`products/<slug>/1.webp`)
/// to its public URL; the domain entities only ever carry URLs.
CatalogCategory categoryFromRow(
  Map<String, dynamic> row, {
  required String Function(String storagePath) imageUrlFor,
}) {
  final imagePath = row['image_path'] as String?;
  return CatalogCategory(
    id: _string(row, 'id'),
    slug: _string(row, 'slug'),
    nameAr: _string(row, 'name_ar'),
    nameEn: _string(row, 'name_en'),
    sortOrder: _int(row, 'sort_order'),
    imageUrl: imagePath == null || imagePath.isEmpty
        ? null
        : imageUrlFor(imagePath),
  );
}

ProductSummary productSummaryFromRow(
  Map<String, dynamic> row, {
  required String Function(String storagePath) imageUrlFor,
}) {
  final compareAt = row['compare_at_price'];
  final createdAt = row['created_at'] as String?;
  return ProductSummary(
    id: _string(row, 'id'),
    categoryId: _string(row, 'category_id'),
    slug: _string(row, 'slug'),
    nameAr: _string(row, 'name_ar'),
    nameEn: _string(row, 'name_en'),
    price: _double(row, 'price'),
    compareAtPrice: compareAt == null
        ? null
        : _toDouble(compareAt, 'compare_at_price'),
    stock: _int(row, 'stock'),
    rating: _double(row, 'rating'),
    ratingCount: _int(row, 'rating_count'),
    isFeatured: row['is_featured'] == true,
    imageUrl: _primaryImageUrl(row['product_images'], imageUrlFor),
    createdAt: createdAt == null ? null : DateTime.tryParse(createdAt),
  );
}

/// The primary image is the embedded `product_images` row with the
/// lowest `sort_order`, whatever order the backend returned them in.
String? _primaryImageUrl(
  Object? images,
  String Function(String storagePath) imageUrlFor,
) {
  if (images is! List || images.isEmpty) return null;
  Map<String, dynamic>? primary;
  var primaryOrder = 1 << 62;
  for (final image in images) {
    if (image is! Map) continue;
    final row = Map<String, dynamic>.from(image);
    final order = row['sort_order'];
    final sortOrder = order is num ? order.toInt() : primaryOrder;
    if (primary == null || sortOrder < primaryOrder) {
      primary = row;
      primaryOrder = sortOrder;
    }
  }
  final path = primary?['storage_path'] as String?;
  if (path == null || path.isEmpty) return null;
  return imageUrlFor(path);
}

String _string(Map<String, dynamic> row, String key) {
  final value = row[key];
  if (value is String && value.isNotEmpty) return value;
  throw FormatException('Catalog row is missing "$key".');
}

int _int(Map<String, dynamic> row, String key) {
  final value = row[key];
  if (value is num) return value.toInt();
  throw FormatException('Catalog row is missing "$key".');
}

double _double(Map<String, dynamic> row, String key) =>
    _toDouble(row[key], key);

/// Postgres `numeric` columns arrive as JSON numbers, but accept a
/// numeric string too so a backend serialization change cannot
/// break the home screen.
double _toDouble(Object? value, String key) {
  if (value is num) return value.toDouble();
  if (value is String) {
    final parsed = double.tryParse(value);
    if (parsed != null) return parsed;
  }
  throw FormatException('Catalog row has an invalid "$key".');
}
