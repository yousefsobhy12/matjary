import 'package:matjary/features/cart/domain/entities/cart.dart';

/// The backend calls behind the cart repository. The repository
/// owns failure mapping; this layer only talks to Supabase and
/// throws its own typed exception when there is no session to
/// save under.
abstract class CartRemoteDataSource {
  /// The cart lines, newest added first.
  Future<List<CartLine>> fetchCart();

  /// Adds [quantity] units of a product (or one of its variants).
  /// An existing line's quantity grows instead of duplicating.
  Future<void> addToCart(
    String productId, {
    String? variantId,
    int quantity = 1,
  });

  /// Sets a line's quantity; zero or less removes the line.
  Future<void> updateQuantity(String lineId, int quantity);

  /// Deletes the line, if it exists.
  Future<void> removeFromCart(String lineId);

  /// The `validate_promo_code` RPC result for [code] against
  /// [subtotal]. Never throws for an unknown code — it returns
  /// an invalid [PromoValidation] instead.
  Future<PromoValidation> validatePromo(String code, double subtotal);
}

/// Thrown when a cart write is attempted without a signed-in
/// user. The repository maps it to a session-expired failure; the
/// UI never shows this type.
class CartNotSignedInException implements Exception {
  const new();
}
