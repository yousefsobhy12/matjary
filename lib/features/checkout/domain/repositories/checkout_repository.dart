import 'package:fpdart/fpdart.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/checkout/domain/entities/checkout.dart';

/// Everything checkout needs from the backend: the governorate
/// shipping rates, the account's saved delivery addresses
/// (shared with the profile address book, which manages the
/// same rows checkout picks from), and placing the order
/// through the `place_order` RPC.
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

  /// Every saved address, default first. The profile address
  /// book lists them and checkout pre-selects the default.
  Future<Either<Failure, List<DeliveryAddress>>> fetchAddresses();

  /// Saves [address] and returns it with its row id. A saved
  /// address (non-null id) is updated in place; a new one is
  /// inserted as its own row, never overwriting the default.
  /// [DeliveryAddress.isDefault] makes it the one default (the
  /// account's first address becomes default automatically).
  /// The returned id is what `place_order` snapshots.
  Future<Either<Failure, DeliveryAddress>> saveAddress(DeliveryAddress address);

  /// Deletes a saved address, promoting another to default
  /// when the deleted one was the default.
  Future<Either<Failure, void>> deleteAddress(String addressId);

  /// Makes one saved address the default checkout pre-selects.
  Future<Either<Failure, void>> setDefaultAddress(String addressId);

  /// Places an order for the account's cart, delivered to the
  /// saved address [addressId], applying [promoCode] when the
  /// cart has one and recording [method] on the order. For
  /// card/wallet the order starts unpaid; paying it is
  /// [createPaymentSession] plus the provider screen, and the
  /// webhook settles it.
  Future<Either<Failure, PlacedOrder>> placeOrder({
    required String addressId,
    required CheckoutPaymentMethod method,
    String? promoCode,
  });

  /// Starts (or retries) online payment for an unpaid order:
  /// the Edge Function reads the amount from the order row,
  /// creates the Paymob intention with the secret key and
  /// returns only the public session the SDK opens with.
  Future<Either<Failure, PaymentSession>> createPaymentSession(String orderId);

  /// The latest payment attempt recorded for [orderId], or
  /// null when none exists yet. This read — settled by the
  /// webhook — is how the app learns an order was paid.
  Future<Either<Failure, OrderPayment?>> fetchPaymentState(String orderId);

  /// Abandons an unpaid online order the customer is leaving
  /// behind: one atomic RPC cancels it, restores stock and
  /// returns its items to the cart (merged with whatever is
  /// already there), exactly once however often it is called.
  /// Returns whether this call did the restore. A paid order
  /// fails with [PaymentAlreadyPaidFailure] instead.
  Future<Either<Failure, bool>> abandonUnpaidOrder(String orderId);
}
