import 'package:matjary/features/catalog/domain/entities/product_summary.dart';
import 'package:matjary/features/wishlist/data/datasources/wishlist_remote_data_source.dart';
import 'package:matjary/features/wishlist/data/models/wishlist_models.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

/// [WishlistRemoteDataSource] on the Supabase `wishlist_items`
/// table.
///
/// Only the publishable key ever reaches this client; row level
/// security exposes each user to their own rows only. The insert
/// must carry `user_id` explicitly: the column has no default,
/// and the RLS `with check` (`user_id = auth.uid()`) rejects a
/// row without it — verified live against the project, where an
/// insert of `product_id` alone failed with 42501.
///
/// The list query embeds the product (with its images) under
/// `products`, newest saved first, so the screen renders from a
/// single request. That select shape was verified live too: it
/// returns the saved rows (empty for the demo account, which has
/// saved nothing yet) instead of a PostgREST error.
class SupabaseWishlistDataSource implements WishlistRemoteDataSource {
  new(this._client);

  final supabase.SupabaseClient _client;

  static const String _imageBucket = 'product-images';

  static const String _savedColumns =
      'product_id, created_at, products(id, category_id, slug, '
      'name_ar, name_en, price, compare_at_price, stock, rating, '
      'rating_count, is_featured, created_at, '
      'product_images(storage_path, sort_order))';

  String _imageUrlFor(String storagePath) =>
      _client.storage.from(_imageBucket).getPublicUrl(storagePath);

  String get _userId {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw const WishlistNotSignedInException();
    return userId;
  }

  @override
  Future<List<ProductSummary>> fetchSavedProducts() async {
    final rows = await _client
        .from('wishlist_items')
        .select(_savedColumns)
        .order('created_at', ascending: false);
    return wishlistProductsFromRows(rows, imageUrlFor: _imageUrlFor);
  }

  @override
  Future<Set<String>> fetchSavedProductIds() async {
    final rows = await _client
        .from('wishlist_items')
        .select('product_id')
        .order('created_at', ascending: false);
    return {
      for (final row in rows)
        if (row['product_id'] is String) row['product_id'] as String,
    };
  }

  @override
  Future<void> addToWishlist(String productId) async {
    // `upsert` (not plain insert) so tapping save twice, or a
    // retry after a flaky network, is a no-op instead of a
    // primary-key error: `(user_id, product_id)` is the key.
    await _client.from('wishlist_items').upsert({
      'user_id': _userId,
      'product_id': productId,
    });
  }

  @override
  Future<void> removeFromWishlist(String productId) async {
    await _client
        .from('wishlist_items')
        .delete()
        .eq('user_id', _userId)
        .eq('product_id', productId);
  }
}
