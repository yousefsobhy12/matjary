import 'package:matjary/features/checkout/domain/entities/checkout.dart';

/// The backend calls behind the checkout repository. The
/// repository owns failure mapping; this layer only talks to
/// Supabase and throws its own typed exceptions for the cases
/// the UI explains differently (no session, and the stable
/// `matjary:<code>` errors the `place_order` RPC raises).
abstract class CheckoutRemoteDataSource {
  /// The active governorate shipping rates.
  Future<List<ShippingRate>> fetchShippingRates();

  /// The account's default (or latest) saved address, if any.
  Future<DeliveryAddress?> fetchSavedAddress();

  /// Every saved address, the default first, then the most
  /// recently updated — the order the address book and the
  /// checkout picker show them in.
  Future<List<DeliveryAddress>> fetchAddresses();

  /// Inserts a new address, or updates the saved row [address]
  /// carries the id of, and returns it with its row id. A new
  /// address never overwrites an existing one. When
  /// [DeliveryAddress.isDefault] is set (or it is the account's
  /// first address) it becomes the one default, clearing the
  /// previous default first so the unique index never trips.
  Future<DeliveryAddress> saveAddress(DeliveryAddress address);

  /// Deletes the saved address [addressId]. Deleting the
  /// default promotes the most recently updated remaining
  /// address, so an account with addresses always has a
  /// default for checkout to pre-select.
  Future<void> deleteAddress(String addressId);

  /// Makes [addressId] the one default address. Throws
  /// [AddressNotFoundException] when the row is gone.
  Future<void> setDefaultAddress(String addressId);

  /// The `place_order` RPC recording [method] on the order.
  /// Returns the new order id.
  Future<PlacedOrder> placeOrder({
    required String addressId,
    required CheckoutPaymentMethod method,
    String? promoCode,
  });

  /// The `paymob-create-intention` Edge Function for [orderId].
  Future<PaymentSession> createPaymentSession(String orderId);

  /// The latest `payments` row for [orderId], if any.
  Future<OrderPayment?> fetchPaymentState(String orderId);

  /// The `abandon_unpaid_order` RPC: cancel + restock + cart
  /// restore in one transaction, exactly once. Returns
  /// whether this call performed the restore.
  Future<bool> abandonUnpaidOrder(String orderId);
}

/// A typed error from the payment Edge Function, carrying its
/// stable `error` code (`payment_not_configured`,
/// `order_not_payable`, …). The repository maps it to a
/// failure; the raw provider response never reaches the UI.
class PaymentSessionException implements Exception {
  const new(this.code);

  final String code;
}

/// Thrown when an address write points at a row that no
/// longer exists (deleted on another device). The repository
/// maps it to an address-not-found failure.
class AddressNotFoundException implements Exception {
  const new();
}

/// Thrown when a checkout write is attempted without a
/// signed-in user. The repository maps it to a session-expired
/// failure; the UI never shows this type.
class CheckoutNotSignedInException implements Exception {
  const new();
}

/// A stable error code from the `place_order` RPC, raised as
/// `matjary:<code>` in SQL (see
/// `supabase/migrations/20261209190003_rpcs.sql`). The
/// repository maps each code to a typed failure.
class PlaceOrderException implements Exception {
  const new(this.code);

  /// The code after the `matjary:` prefix, e.g. `cart_empty`.
  final String code;
}
