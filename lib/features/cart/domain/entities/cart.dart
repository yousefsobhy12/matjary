import 'package:equatable/equatable.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';

/// One line of the account's cart: a product (optionally one of
/// its variants) with a quantity.
///
/// Prices are EGP amounts for display only. The unit price is the
/// product price plus the variant's delta, exactly as the product
/// page shows it; anything that charges money is computed
/// server-side from the database (see `docs/backend.md`), and
/// `place_order` re-validates stock and promo codes under lock.
class CartLine extends Equatable {
  const new({
    required this.id,
    required this.productId,
    required this.quantity,
    required this.product,
    required this.unitPrice,
    required this.maxStock,
    this.variantId,
    this.variantLabelAr,
    this.variantLabelEn,
    this.compareAtPrice,
  });

  /// The `cart_items` row id: the handle quantity changes and
  /// removals use, so two lines can never be confused.
  final String id;

  final String productId;

  /// The variant, when the product has one. Null for plain
  /// products — the table's `unique nulls not distinct` keeps
  /// one line per (product, variant) per account.
  final String? variantId;

  /// The variant label ("M · أحمر"), in both languages, so the
  /// cart shows which option was picked without another fetch.
  final String? variantLabelAr;
  final String? variantLabelEn;

  final int quantity;

  /// The product as list screens show it (name, image, rating).
  final ProductSummary product;

  /// What one unit costs: base price plus the variant delta,
  /// never below zero.
  final double unitPrice;

  /// The crossed-out unit price, when the product is on offer.
  final double? compareAtPrice;

  /// The most this line can hold: the variant's stock, or the
  /// product's stock for plain products. The stepper stops here;
  /// the backend re-checks at order time.
  final int maxStock;

  String? variantLabelFor({required bool isArabic}) =>
      isArabic ? variantLabelAr : variantLabelEn;

  bool get hasVariant => variantId != null;

  /// The line total at the current quantity.
  double get lineTotal => unitPrice * quantity;

  /// Whole-percent discount for the offer badge, or null when
  /// the line is not discounted.
  int? get discountPercent {
    final compareAt = compareAtPrice;
    if (compareAt == null || compareAt <= unitPrice) return null;
    final percent = ((compareAt - unitPrice) / compareAt * 100).round();
    return percent > 0 ? percent : null;
  }

  CartLine copyWith({int? quantity}) {
    return CartLine(
      id: id,
      productId: productId,
      quantity: quantity ?? this.quantity,
      product: product,
      unitPrice: unitPrice,
      maxStock: maxStock,
      variantId: variantId,
      variantLabelAr: variantLabelAr,
      variantLabelEn: variantLabelEn,
      compareAtPrice: compareAtPrice,
    );
  }

  @override
  List<Object?> get props => [
    id,
    productId,
    quantity,
    product,
    unitPrice,
    maxStock,
    variantId,
    variantLabelAr,
    variantLabelEn,
    compareAtPrice,
  ];
}

/// The result of checking a promo code against a subtotal, from
/// the `validate_promo_code` RPC (see
/// `supabase/migrations/20261209190003_rpcs.sql`).
///
/// The RPC is a read-only check: it does not reserve the code,
/// and `place_order` re-validates under lock, so a code can still
/// be rejected at order time.
class PromoValidation extends Equatable {
  const new({
    required this.code,
    required this.discountAmount,
    required this.isValid,
  });


  /// The code as the user typed it, trimmed and upper-cased:
  /// the backend matches case-insensitively, so the cart shows
  /// one canonical form.
  final String code;

  /// The discount in EGP the RPC computed for the subtotal it
  /// was checked against. Zero when invalid.
  final double discountAmount;

  final bool isValid;

  @override
  List<Object?> get props => [code, discountAmount, isValid];
}

/// The cart totals, computed client-side from the loaded lines
/// and the validated promo. The promo amount comes from the RPC,
/// never from the app guessing a percentage: the app only
/// subtracts what the backend said the code is worth.
class CartTotals extends Equatable {
  const new({
    required this.subtotal,
    required this.discountAmount,
    required this.total,
    required this.totalQuantity,
    required this.itemCount,
  });

  /// A named factory would trip the
  /// `unnecessary_type_name_in_constructor` lint, so the totals
  /// are built with this static method instead.
  /// The lines' totals before any promo.
  final double subtotal;

  /// The promo discount, already capped at the subtotal.
  final double discountAmount;

  /// What the customer would pay at checkout (before shipping,
  /// which S11 adds from the governorate).
  final double total;

  /// Units across all lines (the nav badge number).
  final int totalQuantity;

  /// Lines in the cart.
  final int itemCount;

  @override
  List<Object?> get props => [
    subtotal,
    discountAmount,
    total,
    totalQuantity,
    itemCount,
  ];
}
