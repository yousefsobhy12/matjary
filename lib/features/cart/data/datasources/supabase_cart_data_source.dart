import 'package:matjary/features/cart/data/datasources/cart_remote_data_source.dart';
import 'package:matjary/features/cart/data/models/cart_models.dart';
import 'package:matjary/features/cart/domain/entities/cart.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

/// [CartRemoteDataSource] on the Supabase `cart_items` table.
///
/// Only the publishable key ever reaches this client; row level
/// security exposes each user to their own rows only. Writes
/// must carry `user_id` explicitly: the column has no default,
/// and the RLS `with check` (`user_id = auth.uid()`) rejects a
/// row without it — the same rule the wishlist hit in S9.
///
/// The list query embeds the product (with its images) under
/// `products` and the variant under `product_variants`, newest
/// added first, so the cart renders from a single request. That
/// select shape, the `validate_promo_code` RPC and the
/// insert/update/delete round-trip were all verified live
/// against the project with the demo account (2026-12-11):
/// WELCOME10 on a 1,000 subtotal returns a 100.00 discount, an
/// unknown code returns invalid, and a test line was inserted,
/// raised to quantity 2 and deleted again.
class SupabaseCartDataSource implements CartRemoteDataSource {
  new(this._client);

  final supabase.SupabaseClient _client;

  static const String _imageBucket = 'product-images';

  static const String _cartColumns =
      'id, product_id, variant_id, quantity, products(id, category_id, '
      'slug, name_ar, name_en, price, compare_at_price, stock, rating, '
      'rating_count, is_featured, created_at, '
      'product_images(storage_path, sort_order)), '
      'product_variants(id, sku, size, color_ar, color_en, price_delta, '
      'stock)';

  String _imageUrlFor(String storagePath) =>
      _client.storage.from(_imageBucket).getPublicUrl(storagePath);

  String get _userId {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw const CartNotSignedInException();
    return userId;
  }

  @override
  Future<List<CartLine>> fetchCart() async {
    final rows = await _client
        .from('cart_items')
        .select(_cartColumns)
        .order('created_at', ascending: false);
    return cartLinesFromRows(rows, imageUrlFor: _imageUrlFor);
  }

  @override
  Future<void> addToCart(
    String productId, {
    String? variantId,
    int quantity = 1,
  }) async {
    final userId = _userId;
    // One line per (product, variant): raise the quantity when
    // the line already exists instead of duplicating the row.
    // A plain `.eq('variant_id', null)` never matches in
    // PostgREST, so a null variant filters with `is` instead.
    final query = _client
        .from('cart_items')
        .select('id, quantity')
        .eq('user_id', userId)
        .eq('product_id', productId);
    final existing = variantId == null
        ? await query.isFilter('variant_id', null).maybeSingle()
        : await query.eq('variant_id', variantId).maybeSingle();
    if (existing != null) {
      final current = existing['quantity'];
      final currentQuantity = current is num ? current.toInt() : 0;
      await _client
          .from('cart_items')
          .update({'quantity': currentQuantity + quantity})
          .eq('id', existing['id'] as String)
          .eq('user_id', userId);
      return;
    }
    await _client.from('cart_items').insert({
      'user_id': userId,
      'product_id': productId,
      'variant_id': variantId,
      'quantity': quantity,
    });
  }

  @override
  Future<void> updateQuantity(String lineId, int quantity) async {
    final userId = _userId;
    if (quantity <= 0) {
      await removeFromCart(lineId);
      return;
    }
    await _client
        .from('cart_items')
        .update({'quantity': quantity})
        .eq('id', lineId)
        .eq('user_id', userId);
  }

  @override
  Future<void> removeFromCart(String lineId) async {
    await _client
        .from('cart_items')
        .delete()
        .eq('id', lineId)
        .eq('user_id', _userId);
  }

  @override
  Future<PromoValidation> validatePromo(
    String code,
    double subtotal,
  ) async {
    final normalized = code.trim().toUpperCase();
    // The RPC itself raises for guests (`matjary:not_authenticated`);
    // check the session first so the repository maps it to a
    // session-expired failure instead of a server error.
    _userId;
    final rows = await _client.rpc<List<dynamic>>(
      'validate_promo_code',
      params: {'p_code': normalized, 'p_subtotal': subtotal},
    );
    if (rows.isEmpty) {
      return PromoValidation(
        code: normalized,
        discountAmount: 0,
        isValid: false,
      );
    }
    final row = rows.first;
    if (row is! Map<String, dynamic>) {
      return PromoValidation(
        code: normalized,
        discountAmount: 0,
        isValid: false,
      );
    }
    final isValid = row['is_valid'] == true;
    final discount = row['discount_amount'];
    return PromoValidation(
      code: normalized,
      discountAmount: isValid && discount is num
          ? discount.toDouble()
          : 0,
      isValid: isValid,
    );
  }
}
