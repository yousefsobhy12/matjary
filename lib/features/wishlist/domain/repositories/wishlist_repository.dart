import 'package:fpdart/fpdart.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';

/// The saved-products list, stored per account in `wishlist_items`
/// (see `supabase/migrations/20261209190001_schema.sql`).
///
/// Row level security limits every row to its owner, so the app
/// never sees another account's wishlist. A guest has no wishlist
/// at all: the router keeps guests out of the tab, and the heart
/// buttons send them to sign-in first.
abstract class WishlistRepository {
  /// Whether the Supabase defines were provided at run time.
  /// Without them every call reports [ConfigurationFailure] and
  /// the screens show it with a retry instead of crashing.
  bool get isConfigured;

  /// The saved products, newest saved first, as list cards show
  /// them. Products whose row vanished (deleted product) are
  /// skipped, never shown as a broken card.
  Future<Either<Failure, List<ProductSummary>>> fetchSavedProducts();

  /// Just the saved ids, for the heart state on cards and the
  /// product page, without fetching every saved product.
  Future<Either<Failure, Set<String>>> fetchSavedProductIds();

  /// Saves a product. Saving twice is a no-op: the table's
  /// primary key is `(user_id, product_id)`.
  Future<Either<Failure, Unit>> addToWishlist(String productId);

  /// Removes a product. Removing one that is not saved is a
  /// no-op, so a double tap cannot fail the screen.
  Future<Either<Failure, Unit>> removeFromWishlist(String productId);
}
