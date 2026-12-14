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
enum CheckoutStatus { loading, ready, empty, error, payment, success }

/// Where an online payment stands on the result screen.
/// [opening] is creating the session / showing the Paymob
/// screen, [verifying] is polling the `payments` table for
/// the webhook's verdict, and the rest are the honest end
/// states that screen explains (with a retry where one can
/// help). Paid is not a phase: it moves to the success
/// status like a cash-on-delivery order.
enum CheckoutPaymentPhase {
  opening,
  verifying,
  failed,
  cancelled,
  pending,
  unavailable,
}

class CheckoutState extends Equatable {
  const new({
    this.status = CheckoutStatus.loading,
    this.rates = const [],
    this.addresses = const [],
    this.selectedAddressId,
    this.addingNewAddress = false,
    this.governorateCode,
    this.latitude,
    this.longitude,
    this.pinDropped = false,
    this.placing = false,
    this.failure,
    this.order,
    this.paidTotal,
    this.paymentMethod = CheckoutPaymentMethod.cashOnDelivery,
    this.paymentPhase = CheckoutPaymentPhase.opening,
    this.paidOnline = false,
    this.leavingPayment = false,
  });

  final CheckoutStatus status;

  /// The active governorate rates for the picker.
  final List<ShippingRate> rates;

  /// The account's saved addresses, default first.
  final List<DeliveryAddress> addresses;

  /// The saved address picked for this order. The default is
  /// pre-selected on load.
  final String? selectedAddressId;

  /// The customer chose "add a new address" over a saved one:
  /// the form shows, and placing inserts a new row instead of
  /// overwriting any saved address.
  final bool addingNewAddress;

  /// The picked saved address, if any.
  DeliveryAddress? get selectedAddress {
    for (final address in addresses) {
      if (address.id == selectedAddressId) return address;
    }
    return null;
  }

  /// Whether the new-address form is what placing will save:
  /// chosen explicitly, or the account has no saved address.
  bool get usingNewAddress => addingNewAddress || addresses.isEmpty;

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

  /// The picked payment method: cash on delivery, or Paymob
  /// by card or wallet. Recorded on the order by
  /// `place_order`, so it cannot change after placing.
  final CheckoutPaymentMethod paymentMethod;

  /// The online payment's phase, on the payment status.
  final CheckoutPaymentPhase paymentPhase;

  /// The success status was reached by a webhook-confirmed
  /// online payment, not cash on delivery — the success
  /// screen words the amount differently.
  final bool paidOnline;

  /// Leaving an unpaid result screen is in flight: the order
  /// is being cancelled and its items returned to the cart.
  /// Buttons stay inert so a double tap cannot race it (the
  /// RPC is idempotent regardless).
  final bool leavingPayment;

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
    List<DeliveryAddress>? addresses,
    String? selectedAddressId,
    bool? addingNewAddress,
    String? governorateCode,
    double? latitude,
    double? longitude,
    bool? pinDropped,
    bool? placing,
    Failure? failure,
    PlacedOrder? order,
    double? paidTotal,
    CheckoutPaymentMethod? paymentMethod,
    CheckoutPaymentPhase? paymentPhase,
    bool? paidOnline,
    bool? leavingPayment,
    bool clearFailure = false,
  }) {
    return CheckoutState(
      status: status ?? this.status,
      rates: rates ?? this.rates,
      addresses: addresses ?? this.addresses,
      selectedAddressId: selectedAddressId ?? this.selectedAddressId,
      addingNewAddress: addingNewAddress ?? this.addingNewAddress,
      governorateCode: governorateCode ?? this.governorateCode,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      pinDropped: pinDropped ?? this.pinDropped,
      placing: placing ?? this.placing,
      failure: clearFailure ? null : failure ?? this.failure,
      order: order ?? this.order,
      paidTotal: paidTotal ?? this.paidTotal,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentPhase: paymentPhase ?? this.paymentPhase,
      paidOnline: paidOnline ?? this.paidOnline,
      leavingPayment: leavingPayment ?? this.leavingPayment,
    );
  }

  @override
  List<Object?> get props => [
    status,
    rates,
    addresses,
    selectedAddressId,
    addingNewAddress,
    governorateCode,
    latitude,
    longitude,
    pinDropped,
    placing,
    failure,
    order,
    paidTotal,
    paymentMethod,
    paymentPhase,
    paidOnline,
    leavingPayment,
  ];
}
