import 'package:matjary/features/product/data/datasources/product_remote_data_source.dart';
import 'package:matjary/features/product/data/models/product_models.dart';
import 'package:matjary/features/product/domain/entities/product_details.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

/// [ProductRemoteDataSource] on the Supabase catalog tables.
///
/// Only the publishable key ever reaches this client; row level
/// security exposes active rows to guests and forbids writes. The
/// explicit `is_active` filters restate that rule in the query so
/// the intent is visible here too. Image columns store bucket
/// paths, resolved to public URLs at this layer.
class SupabaseProductDataSource implements ProductRemoteDataSource {
  new(this._client);

  final supabase.SupabaseClient _client;

  static const String _imageBucket = 'product-images';

  static const String _detailsColumns =
      'id, category_id, slug, name_ar, name_en, description_ar, '
      'description_en, price, compare_at_price, stock, rating, '
      'rating_count, is_featured, categories(name_ar, name_en), '
      'product_images(storage_path, sort_order), '
      'product_variants(id, sku, size, color_ar, color_en, '
      'price_delta, stock, is_active, created_at)';

  String _imageUrlFor(String storagePath) =>
      _client.storage.from(_imageBucket).getPublicUrl(storagePath);

  @override
  Future<ProductDetails> fetchProductDetails(String productId) async {
    final row = await _client
        .from('products')
        .select(_detailsColumns)
        .eq('id', productId)
        .eq('is_active', true)
        // Variants keep the order they were created in, which is
        // the size order (S, M, L, XL / 41..45) in the seed.
        .order('created_at', referencedTable: 'product_variants')
        .maybeSingle();
    if (row == null) throw ProductNotFoundException(productId);
    return productDetailsFromRow(row, imageUrlFor: _imageUrlFor);
  }
}
