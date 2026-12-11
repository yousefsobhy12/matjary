import 'package:matjary/features/catalog/domain/entities/product_summary.dart';

/// The backend calls behind the wishlist repository. The
/// repository owns failure mapping; this layer only talks to
/// Supabase and throws its own typed exception when there is no
/// session to save under.
abstract class WishlistRemoteDataSource {
  /// The saved products, newest saved first.
  Future<List<ProductSummary>> fetchSavedProducts();

  /// Just the saved product ids.
  Future<Set<String>> fetchSavedProductIds();

  /// Inserts a `(user_id, product_id)` row. A duplicate is a
  /// no-op (primary key), not an error.
  Future<void> addToWishlist(String productId);

  /// Deletes the row for this product, if one exists.
  Future<void> removeFromWishlist(String productId);
}

/// Thrown when a wishlist write is attempted without a signed-in
/// user. The repository maps it to a session-expired failure; the
/// UI never shows this type.
class WishlistNotSignedInException implements Exception {
  const new();
}
