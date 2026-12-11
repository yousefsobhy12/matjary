import 'package:fpdart/fpdart.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/cart/domain/entities/cart.dart';

/// The account's cart, stored per account in `cart_items`
/// (see `supabase/migrations/20261209190001_schema.sql`).
///
/// Row level security limits every row to its owner, so the app
/// never sees another account's cart. A guest has no cart at
/// all: the router keeps guests out of the tab, and the buy bar
/// sends them to sign-in first.
abstract class CartRepository {
  /// Whether the Supabase defines were provided at run time.
  /// Without them every call reports [ConfigurationFailure] and
  /// the screens show it with a retry instead of crashing.
  bool get isConfigured;

  /// The cart lines, newest added first, with their products
  /// and variant labels embedded. Lines whose product vanished
  /// (deleted product) are skipped, never shown as a broken row.
  Future<Either<Failure, List<CartLine>>> fetchCart();

  /// Adds one unit (or [quantity] units) of a product — or one
  /// of its variants — to the cart. Adding a line that is already
  /// there raises its quantity instead of duplicating the row:
  /// the table keeps one line per (product, variant) per account.
  Future<Either<Failure, Unit>> addToCart(
    String productId, {
    String? variantId,
    int quantity = 1,
  });

  /// Sets a line's quantity. A quantity of zero or less removes
  /// the line, so the stepper's lowest step is a delete.
  Future<Either<Failure, Unit>> updateQuantity(
    String lineId,
    int quantity,
  );

  /// Removes a line. Removing one that is already gone is a
  /// no-op, so a double tap cannot fail the screen.
  Future<Either<Failure, Unit>> removeFromCart(String lineId);

  /// Checks a promo code against [subtotal] with the
  /// `validate_promo_code` RPC. An unknown, expired or
  /// below-minimum code returns an invalid [PromoValidation],
  /// not a failure — the cart shows "invalid code" and stays.
  Future<Either<Failure, PromoValidation>> validatePromo(
    String code,
    double subtotal,
  );
}
