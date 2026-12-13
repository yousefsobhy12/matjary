import 'package:fpdart/fpdart.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/checkout/domain/entities/checkout.dart';

/// Everything checkout needs from the backend: the governorate
/// shipping rates, the account's saved delivery address, and
/// placing the order through the `place_order` RPC.
///
/// The app never sends a total the backend trusts. The RPC
/// re-reads prices, stock, the promo code and the shipping fee
/// from the database inside one transaction, decrements stock
/// and empties the cart; the amounts on screen are display only.
abstract class CheckoutRepository {
  /// Whether the Supabase defines were provided at run time.
  bool get isConfigured;

  /// The active governorate rates, in the seeded order the
  /// picker shows them. Public read, like the catalog.
  Future<Either<Failure, List<ShippingRate>>> fetchShippingRates();

  /// The account's saved delivery address — the default one, or
  /// the most recently updated — or null when the account has
  /// never checked out. The form pre-fills from it.
  Future<Either<Failure, DeliveryAddress?>> fetchSavedAddress();

  /// Saves [address] as the account's default delivery address
  /// and returns it with its row id. A saved address (non-null
  /// id) is updated in place; a new one is inserted. The
  /// returned id is what `place_order` snapshots.
  Future<Either<Failure, DeliveryAddress>> saveAddress(DeliveryAddress address);

  /// Places a cash-on-delivery order for the account's cart,
  /// delivered to the saved address [addressId], applying
  /// [promoCode] when the cart has one. Card and wallet payment
  /// arrive with Paymob in S12; until then cash on delivery is
  /// the only method, so it is not a parameter.
  Future<Either<Failure, PlacedOrder>> placeOrder({
    required String addressId,
    String? promoCode,
  });
}
