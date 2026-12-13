import 'package:equatable/equatable.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/cart/domain/entities/cart.dart';
import 'package:matjary/features/checkout/domain/entities/checkout.dart';
import 'package:matjary/features/checkout/domain/usecases/calculate_checkout_totals.dart';

/// The checkout states: loading the rates and saved address,
/// the form, an empty cart (nothing to order), a load error,
/// and the placed order. Placing is a flag on the form state,
/// not its own status, so the form stays visible (and inert)
/// while the order goes through.
enum CheckoutStatus { loading, ready, empty, error, success }

class CheckoutState extends Equatable {
  const new({
    this.status = CheckoutStatus.loading,
    this.rates = const [],
    this.savedAddress,
    this.governorateCode,
    this.latitude,
    this.longitude,
    this.pinDropped = false,
    this.placing = false,
    this.failure,
    this.order,
    this.paidTotal,
  });

  final CheckoutStatus status;

  /// The active governorate rates for the picker.
  final List<ShippingRate> rates;

  /// The saved address the form pre-filled from, if any. Its id
  /// is reused on save so checkout updates the same row.
  final DeliveryAddress? savedAddress;

  /// The picked governorate; drives the shipping fee shown.
  final String? governorateCode;

  /// The map pin, once dropped (or loaded from the saved
  /// address). [pinDropped] separates "the map happens to be
  /// centered on Cairo" from "the customer put the pin here".
  final double? latitude;
  final double? longitude;
  final bool pinDropped;

  /// An order placement is in flight; the confirm button stays
  /// inert so a double tap cannot place two orders. The RPC
  /// also locks the cart, so even a raced second call fails
  /// with an empty cart instead of double-ordering.
  final bool placing;

  /// The load failure (error status) or the last placement
  /// failure, shown over the form until the next attempt.
  final Failure? failure;

  /// The placed order, on the success status.
  final PlacedOrder? order;

  /// What to pay on delivery for the placed order, captured
  /// before the cart empties so the success screen can quote
  /// it after the lines are gone.
  final double? paidTotal;

  ShippingRate? get selectedRate {
    for (final rate in rates) {
      if (rate.governorateCode == governorateCode) return rate;
    }
    return null;
  }

  CheckoutTotals totalsFor(CartTotals cart) =>
      const CalculateCheckoutTotals()(cart, shipping: selectedRate);

  CheckoutState copyWith({
    CheckoutStatus? status,
    List<ShippingRate>? rates,
    DeliveryAddress? savedAddress,
    String? governorateCode,
    double? latitude,
    double? longitude,
    bool? pinDropped,
    bool? placing,
    Failure? failure,
    PlacedOrder? order,
    double? paidTotal,
    bool clearFailure = false,
  }) {
    return CheckoutState(
      status: status ?? this.status,
      rates: rates ?? this.rates,
      savedAddress: savedAddress ?? this.savedAddress,
      governorateCode: governorateCode ?? this.governorateCode,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      pinDropped: pinDropped ?? this.pinDropped,
      placing: placing ?? this.placing,
      failure: clearFailure ? null : failure ?? this.failure,
      order: order ?? this.order,
      paidTotal: paidTotal ?? this.paidTotal,
    );
  }

  @override
  List<Object?> get props => [
    status,
    rates,
    savedAddress,
    governorateCode,
    latitude,
    longitude,
    pinDropped,
    placing,
    failure,
    order,
    paidTotal,
  ];
}
