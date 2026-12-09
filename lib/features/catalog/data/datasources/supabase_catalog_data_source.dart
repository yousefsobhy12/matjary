import 'package:matjary/features/catalog/data/datasources/catalog_remote_data_source.dart';
import 'package:matjary/features/catalog/data/models/catalog_models.dart';
import 'package:matjary/features/catalog/domain/entities/catalog_category.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

/// [CatalogRemoteDataSource] on the Supabase catalog tables.
///
/// Only the publishable key ever reaches this client; row level
/// security exposes active rows to guests and forbids writes. The
/// explicit `is_active` filters restate that rule in the query so
/// the intent is visible here too. Image columns store bucket
/// paths, resolved to public URLs at this layer.
class SupabaseCatalogDataSource implements CatalogRemoteDataSource {
  new(this._client);

  final supabase.SupabaseClient _client;

  static const String _imageBucket = 'product-images';

  static const String _categoryColumns =
      'id, slug, name_ar, name_en, image_path, sort_order';

  static const String _productColumns =
      'id, category_id, slug, name_ar, name_en, price, '
      'compare_at_price, stock, rating, rating_count, is_featured, '
      'created_at, product_images(storage_path, sort_order)';

  String _imageUrlFor(String storagePath) =>
      _client.storage.from(_imageBucket).getPublicUrl(storagePath);

  @override
  Future<List<CatalogCategory>> fetchCategories() async {
    final rows = await _client
        .from('categories')
        .select(_categoryColumns)
        .eq('is_active', true)
        .order('sort_order', ascending: true)
        .order('name_en', ascending: true);
    return [
      for (final row in rows) categoryFromRow(row, imageUrlFor: _imageUrlFor),
    ];
  }

  @override
  Future<List<ProductSummary>> fetchFeaturedProducts({
    required int limit,
  }) async {
    final rows = await _client
        .from('products')
        .select(_productColumns)
        .eq('is_active', true)
        .eq('is_featured', true)
        .order('rating', ascending: false)
        .order('rating_count', ascending: false)
        .limit(limit);
    return _products(rows);
  }

  @override
  Future<List<ProductSummary>> fetchNewArrivals({required int limit}) async {
    final rows = await _client
        .from('products')
        .select(_productColumns)
        .eq('is_active', true)
        // id breaks created_at ties (seed rows share a timestamp)
        // so the order is stable between loads.
        .order('created_at', ascending: false)
        .order('id', ascending: false)
        .limit(limit);
    return _products(rows);
  }

  List<ProductSummary> _products(List<Map<String, dynamic>> rows) {
    return [
      for (final row in rows)
        productSummaryFromRow(row, imageUrlFor: _imageUrlFor),
    ];
  }
}
