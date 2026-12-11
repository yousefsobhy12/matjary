import 'package:matjary/features/cart/domain/entities/cart.dart';

/// The cart totals: a usecase because the subtotal, the capped
/// promo discount and the payable total are real logic the
/// checkout (S11) will reuse, not a one-screen formula.
///
/// The promo amount itself always comes from the
/// `validate_promo_code` RPC; this only subtracts what the
/// backend said the code is worth, capped at the subtotal.
class CalculateCartTotals {
  const new();

  CartTotals call(List<CartLine> lines, {PromoValidation? promo}) {
    var subtotal = 0.0;
    var totalQuantity = 0;
    for (final line in lines) {
      subtotal += line.lineTotal;
      totalQuantity += line.quantity;
    }
    // The RPC already capped the discount at the subtotal it was
    // checked against; clamp again so a smaller cart after a
    // removal can never show a negative total.
    final discount = promo == null || !promo.isValid
        ? 0.0
        : promo.discountAmount.clamp(0, subtotal).toDouble();
    return CartTotals(
      subtotal: subtotal,
      discountAmount: discount,
      total: subtotal - discount,
      totalQuantity: totalQuantity,
      itemCount: lines.length,
    );
  }
}
