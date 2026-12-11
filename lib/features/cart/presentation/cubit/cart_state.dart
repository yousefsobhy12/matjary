import 'package:equatable/equatable.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/cart/domain/entities/cart.dart';
import 'package:matjary/features/cart/domain/usecases/calculate_cart_totals.dart';

/// The cart states: loading, lines with totals, nothing in the
/// cart yet, and error. Empty is its own state (the account
/// simply has not added anything), not an error.
enum CartStatus { loading, loaded, empty, error }

class CartState extends Equatable {
  const new({
    this.status = CartStatus.loading,
    this.lines = const [],
    this.promo,
    this.promoError = false,
    this.promoApplying = false,
    this.failure,
    this.isRefreshing = false,
    this.updatingIds = const {},
  });

  final CartStatus status;

  /// The cart lines, newest added first.
  final List<CartLine> lines;

  /// The applied promo, validated by the RPC. Null when no code
  /// is applied (or the code turned out invalid).
  final PromoValidation? promo;

  /// The last promo code was invalid for the current subtotal.
  /// Shown under the promo field until a valid code lands or the
  /// field is cleared.
  final bool promoError;

  /// A promo validation is in flight; the apply button stays
  /// inert until it lands, so a double tap cannot queue two
  /// validations.
  final bool promoApplying;

  /// The last load failure: shown as the error state, or as a
  /// transient message when a reload fails over lines already on
  /// screen.
  final Failure? failure;

  /// A reload over visible lines (pull-to-refresh): the list
  /// stays instead of blanking to a skeleton.
  final bool isRefreshing;

  /// Lines whose quantity/remove request is in flight; their
  /// steppers stay inert until it lands, so a double tap cannot
  /// queue two opposite writes.
  final Set<String> updatingIds;

  /// The totals for the lines on screen, with the applied promo.
  CartTotals get totals =>
      const CalculateCartTotals()(lines, promo: promo);

  /// Units across all lines — the nav badge number.
  int get totalQuantity => totals.totalQuantity;

  bool isUpdating(String lineId) => updatingIds.contains(lineId);

  CartLine? lineFor(String productId, String? variantId) {
    for (final line in lines) {
      if (line.productId == productId && line.variantId == variantId) {
        return line;
      }
    }
    return null;
  }

  CartState copyWith({
    CartStatus? status,
    List<CartLine>? lines,
    PromoValidation? promo,
    bool? promoError,
    bool? promoApplying,
    Failure? failure,
    bool? isRefreshing,
    Set<String>? updatingIds,
    bool clearPromo = false,
    bool clearFailure = false,
  }) {
    return CartState(
      status: status ?? this.status,
      lines: lines ?? this.lines,
      promo: clearPromo ? null : promo ?? this.promo,
      promoError: promoError ?? this.promoError,
      promoApplying: promoApplying ?? this.promoApplying,
      failure: clearFailure ? null : failure ?? this.failure,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      updatingIds: updatingIds ?? this.updatingIds,
    );
  }

  @override
  List<Object?> get props => [
    status,
    lines,
    promo,
    promoError,
    promoApplying,
    failure,
    isRefreshing,
    updatingIds,
  ];
}
