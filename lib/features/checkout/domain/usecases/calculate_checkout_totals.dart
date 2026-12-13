import 'package:matjary/features/cart/domain/entities/cart.dart';
import 'package:matjary/features/checkout/domain/entities/checkout.dart';

/// The payable-on-delivery breakdown: cart subtotal, minus the
/// promo discount the backend validated, plus the governorate
/// shipping fee.
///
/// A usecase because the clamping rules are real logic: the
/// discount can never exceed the subtotal, and a missing
/// governorate (rates still loading, or none picked yet) shows
/// no shipping rather than guessing a fee. `place_order`
/// recomputes every amount server-side.
class CalculateCheckoutTotals {
  const new();

  CheckoutTotals call(CartTotals cart, {ShippingRate? shipping}) {
    final discount = cart.discountAmount.clamp(0, cart.subtotal).toDouble();
    final fee = shipping?.fee ?? 0;
    return CheckoutTotals(
      subtotal: cart.subtotal,
      discountAmount: discount,
      shippingFee: fee,
      total: cart.subtotal - discount + fee,
    );
  }
}
