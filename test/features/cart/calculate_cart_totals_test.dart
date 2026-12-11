import 'package:flutter_test/flutter_test.dart';
import 'package:matjary/features/cart/domain/entities/cart.dart';
import 'package:matjary/features/cart/domain/usecases/calculate_cart_totals.dart';

import '../../helpers/fake_cart_repository.dart';

void main() {
  const usecase = CalculateCartTotals();

  test('empty cart totals are all zero', () {
    final totals = usecase(const []);

    expect(totals.subtotal, 0);
    expect(totals.discountAmount, 0);
    expect(totals.total, 0);
    expect(totals.totalQuantity, 0);
    expect(totals.itemCount, 0);
  });

  test('subtotal and quantity sum across lines without a promo', () {
    final totals = usecase([
      FakeCartRepository.sampleLine,
      FakeCartRepository.sampleSecondLine,
    ]);

    // 55,000 x 1 + 32,000 x 2.
    expect(totals.subtotal, 119000);
    expect(totals.discountAmount, 0);
    expect(totals.total, 119000);
    expect(totals.totalQuantity, 3);
    expect(totals.itemCount, 2);
  });

  test('a valid promo subtracts the validated discount', () {
    final totals = usecase(
      [FakeCartRepository.sampleLine],
      promo: const PromoValidation(
        code: 'SAVE100',
        discountAmount: 100,
        isValid: true,
      ),
    );

    expect(totals.subtotal, 55000);
    expect(totals.discountAmount, 100);
    expect(totals.total, 54900);
  });

  test('an invalid promo changes nothing', () {
    final totals = usecase(
      [FakeCartRepository.sampleLine],
      promo: const PromoValidation(code: 'NOPE', discountAmount: 0, isValid: false),
    );

    expect(totals.discountAmount, 0);
    expect(totals.total, 55000);
  });

  test('the discount never exceeds the subtotal', () {
    final totals = usecase(
      [FakeCartRepository.sampleLine.copyWith(quantity: 1)],
      promo: const PromoValidation(
        code: 'SAVE100',
        discountAmount: 999999,
        isValid: true,
      ),
    );

    expect(totals.total, 0);
    expect(totals.discountAmount, 55000);
  });
}
