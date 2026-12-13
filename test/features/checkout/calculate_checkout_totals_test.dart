import 'package:flutter_test/flutter_test.dart';
import 'package:matjary/features/cart/domain/entities/cart.dart';
import 'package:matjary/features/checkout/domain/entities/checkout.dart';
import 'package:matjary/features/checkout/domain/usecases/calculate_checkout_totals.dart';

void main() {
  const usecase = CalculateCheckoutTotals();
  const cairo = ShippingRate(
    governorateCode: 'cairo',
    nameAr: 'القاهرة',
    nameEn: 'Cairo',
    fee: 50,
    minDeliveryDays: 1,
    maxDeliveryDays: 2,
  );

  CartTotals cart({double subtotal = 1000, double discount = 0}) {
    return CartTotals(
      subtotal: subtotal,
      discountAmount: discount,
      total: subtotal - discount,
      totalQuantity: 1,
      itemCount: 1,
    );
  }

  test('adds the governorate shipping fee to the payable total', () {
    final totals = usecase(cart(), shipping: cairo);

    expect(totals.subtotal, 1000);
    expect(totals.discountAmount, 0);
    expect(totals.shippingFee, 50);
    expect(totals.total, 1050);
  });

  test('subtracts the validated promo before shipping', () {
    final totals = usecase(cart(discount: 100), shipping: cairo);

    expect(totals.discountAmount, 100);
    expect(totals.total, 950);
  });

  test('no governorate yet shows no shipping instead of guessing', () {
    final totals = usecase(cart(discount: 100));

    expect(totals.shippingFee, 0);
    expect(totals.total, 900);
  });

  test('the discount never exceeds the subtotal', () {
    final totals = usecase(cart(subtotal: 80, discount: 100), shipping: cairo);

    expect(totals.discountAmount, 80);
    expect(totals.total, 50);
  });
}
