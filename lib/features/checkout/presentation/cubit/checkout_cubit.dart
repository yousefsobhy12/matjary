import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:matjary/features/cart/presentation/cubit/cart_state.dart';
import 'package:matjary/features/checkout/domain/entities/checkout.dart';
import 'package:matjary/features/checkout/domain/repositories/checkout_repository.dart';
import 'package:matjary/features/checkout/domain/services/payment_gateway.dart';
import 'package:matjary/features/checkout/presentation/cubit/checkout_state.dart';

/// The checkout form's logic: load the governorate rates and
/// the saved addresses (the default pre-selected), track the
/// picked address or new-address form, its governorate and map
/// pin, then save the address and place the order through the
/// `place_order` RPC.
///
/// The cart itself stays owned by the app-wide [CartCubit]:
/// checkout reads its lines, totals and applied promo, and
/// refreshes it after a placed order (the RPC emptied it
/// server-side). One cubit per checkout visit, like the
/// product page, so a half-filled form never leaks into the
/// next visit.
class CheckoutCubit extends Cubit<CheckoutState> {
  new(
    this._repository,
    this._cartCubit, {
    this._paymentGateway,
    this.pollInterval = const Duration(seconds: 2),
    this.pollAttempts = 15,
  }) : super(const CheckoutState());

  final CheckoutRepository _repository;
  final CartCubit _cartCubit;

  /// Opens the Paymob screen. Null only in tests that never
  /// pick an online method; the app always wires the SDK.
  final PaymentGateway? _paymentGateway;

  /// How often, and how many times, the result screen re-reads
  /// the payment attempt while waiting for the webhook.
  /// Injectable so tests poll instantly.
  final Duration pollInterval;
  final int pollAttempts;

  /// True while a payment attempt (session, screen, poll) is
  /// in flight, so retry taps cannot open two screens.
  bool _paying = false;

  /// The in-flight leave (cancel + cart restore), shared by
  /// every leave tap so a double tap joins the same call
  /// instead of starting a second one.
  Future<Failure?>? _leaving;

  /// Loads the cart, then the rates and saved addresses together.
  /// An empty cart is its own state — there is nothing to
  /// order — and the rates are not fetched for it.
  Future<void> load() async {
    emit(state.copyWith(status: CheckoutStatus.loading, clearFailure: true));
    await _cartCubit.load();
    if (isClosed) return;
    final cart = _cartCubit.state;
    if (cart.status == CartStatus.error) {
      emit(
        state.copyWith(
          status: CheckoutStatus.error,
          failure: cart.failure ?? const UnexpectedFailure(),
        ),
      );
      return;
    }
    if (cart.lines.isEmpty) {
      emit(state.copyWith(status: CheckoutStatus.empty));
      return;
    }

    final (ratesResult, addressResult) = await (
      _repository.fetchShippingRates(),
      _repository.fetchAddresses(),
    ).wait;
    if (isClosed) return;
    final rates = ratesResult.fold((_) => null, (value) => value);
    if (rates == null) {
      final failure = ratesResult.fold(
        (value) => value,
        (_) => const UnexpectedFailure(),
      );
      emit(state.copyWith(status: CheckoutStatus.error, failure: failure));
      return;
    }
    if (rates.isEmpty) {
      emit(
        state.copyWith(
          status: CheckoutStatus.error,
          failure: const ShippingUnavailableFailure(),
        ),
      );
      return;
    }
    final addresses = addressResult.fold((_) => null, (value) => value);
    final addressFailure = addressResult.fold((value) => value, (_) => null);
    if (addressFailure != null || addresses == null) {
      emit(
        state.copyWith(
          status: CheckoutStatus.error,
          failure: addressFailure ?? const UnexpectedFailure(),
        ),
      );
      return;
    }

    // Pre-select the default address (the list is default
    // first) and its governorate when still deliverable, else
    // the cheapest rate (Cairo/Giza first) for a new address.
    final selected = addresses.isEmpty ? null : addresses.first;
    final selectedCode = selected?.governorateCode;
    final governorateCode =
        rates.any((rate) => rate.governorateCode == selectedCode)
        ? selectedCode
        : rates.first.governorateCode;
    emit(
      state.copyWith(
        status: CheckoutStatus.ready,
        rates: rates,
        addresses: addresses,
        selectedAddressId: selected?.id,
        addingNewAddress: false,
        governorateCode: governorateCode,
        latitude: selected?.latitude,
        longitude: selected?.longitude,
        pinDropped: selected?.hasPin ?? false,
        clearFailure: true,
      ),
    );
  }

  /// Picks a saved address for this order: its governorate
  /// drives the shipping fee and its pin counts as dropped.
  void selectAddress(String addressId) {
    if (state.placing) return;
    DeliveryAddress? picked;
    for (final address in state.addresses) {
      if (address.id == addressId) picked = address;
    }
    if (picked == null) return;
    emit(
      state.copyWith(
        selectedAddressId: picked.id,
        addingNewAddress: false,
        governorateCode:
            state.rates.any(
              (rate) => rate.governorateCode == picked!.governorateCode,
            )
            ? picked.governorateCode
            : state.governorateCode,
        latitude: picked.latitude,
        longitude: picked.longitude,
        pinDropped: picked.hasPin,
      ),
    );
  }

  /// Switches to the new-address form. Placing then inserts a
  /// new saved row; no existing address is overwritten.
  void startNewAddress() {
    if (state.placing || state.addingNewAddress) return;
    emit(state.copyWith(addingNewAddress: true, pinDropped: false));
  }

  /// Saves an edit of a saved address from the checkout
  /// picker. The address carries its row id, so the same row
  /// is updated — never a new one — and it stays (or becomes)
  /// the default exactly as the form's toggle said. On
  /// success the edited address is the selected one and the
  /// shipping fee and pin follow it; on failure nothing in
  /// the picker changes. Returns null on success, or the
  /// failure to show over the editor.
  Future<Failure?> updateSavedAddress(DeliveryAddress address) {
    if (state.placing || state.status != CheckoutStatus.ready) {
      return Future.value();
    }
    return _repository.saveAddress(address).then((result) {
      if (isClosed) return null;
      return result.fold((failure) => failure, (saved) {
        emit(_withSavedAddress(saved));
        return null;
      });
    });
  }

  /// The picker state with [saved] applied: the row replaces
  /// its old copy (clearing the old default when it became
  /// the default), the list stays default-first, and the
  /// saved address is selected with its governorate and pin.
  CheckoutState _withSavedAddress(DeliveryAddress saved) {
    return state.copyWith(
      addresses: [
        for (final address in state.addresses)
          if (address.id != saved.id)
            if (saved.isDefault)
              address.copyWith(isDefault: false)
            else
              address,
        saved,
      ]..sort((a, b) => (b.isDefault ? 1 : 0) - (a.isDefault ? 1 : 0)),
      selectedAddressId: saved.id,
      addingNewAddress: false,
      governorateCode:
          state.rates.any(
            (rate) => rate.governorateCode == saved.governorateCode,
          )
          ? saved.governorateCode
          : state.governorateCode,
      latitude: saved.latitude,
      longitude: saved.longitude,
      pinDropped: saved.hasPin,
    );
  }

  /// Picks the delivery governorate; the shipping fee and the
  /// payable total follow it.
  void selectGovernorate(String governorateCode) {
    if (state.governorateCode == governorateCode) return;
    emit(state.copyWith(governorateCode: governorateCode));
  }

  /// Picks how the order is paid. Locked once placing starts:
  /// the method is recorded on the order row.
  void selectPaymentMethod(CheckoutPaymentMethod method) {
    if (state.placing || state.paymentMethod == method) return;
    emit(state.copyWith(paymentMethod: method));
  }

  /// The customer moved the map pin (drag or tap). The first
  /// move is what counts as dropping the pin.
  void pinMoved(double latitude, double longitude) {
    emit(
      state.copyWith(
        latitude: latitude,
        longitude: longitude,
        pinDropped: true,
      ),
    );
  }

  /// Saves [address] as the default delivery address, then
  /// places the cash-on-delivery order for the cart, applying
  /// the cart's promo code when one is applied.
  ///
  /// Returns null on success (the state moves to the success
  /// status) or the failure to show over the form. A second
  /// call while one is in flight is ignored, so a double tap
  /// cannot place two orders.
  Future<Failure?> placeOrder(DeliveryAddress address) async {
    if (state.placing || state.status != CheckoutStatus.ready) return null;
    if (_cartCubit.state.lines.isEmpty) {
      emit(state.copyWith(status: CheckoutStatus.empty));
      return const EmptyCartFailure();
    }
    emit(state.copyWith(placing: true, clearFailure: true));

    final savedResult = await _repository.saveAddress(address);
    if (isClosed) return null;
    final saved = savedResult.fold((_) => null, (value) => value);
    if (saved == null) {
      final failure = savedResult.fold(
        (value) => value,
        (_) => const UnexpectedFailure(),
      );
      emit(state.copyWith(placing: false, failure: failure));
      return failure;
    }
    // Keep the saved row in state: if placing fails, the retry
    // reuses this address instead of inserting another, and a
    // new address joins the picker as the selected one.
    emit(_withSavedAddress(saved));

    final promoCode = _cartCubit.state.promo?.code;
    final payable = state.totalsFor(_cartCubit.state.totals).total;
    final method = state.paymentMethod;
    final orderResult = await _repository.placeOrder(
      addressId: saved.id ?? '',
      method: method,
      promoCode: promoCode,
    );
    if (isClosed) return null;
    final failure = orderResult.fold(
      (failure) {
        if (failure is InvalidPromoFailure) {
          // The code died between the cart check and now; drop
          // it so the retry the message asks for can succeed.
          _cartCubit.removePromo();
        }
        if (failure is EmptyCartFailure) {
          emit(
            state.copyWith(
              status: CheckoutStatus.empty,
              placing: false,
              failure: failure,
            ),
          );
        } else {
          emit(state.copyWith(placing: false, failure: failure));
        }
        return failure;
      },
      (order) {
        // The RPC emptied the cart server-side whichever way
        // the order is paid; mirror that in the app-wide cart
        // (badge, tab) without blocking on the reload.
        _cartCubit.removePromo();
        unawaited(_cartCubit.refresh());
        if (method.isPaymob) {
          // The order exists but is unpaid: hand over to the
          // payment result screen, which opens Paymob and then
          // waits for the webhook's verdict.
          emit(
            state.copyWith(
              status: CheckoutStatus.payment,
              placing: false,
              order: order,
              paidTotal: payable,
              paymentPhase: CheckoutPaymentPhase.opening,
              clearFailure: true,
            ),
          );
          unawaited(_payForOrder());
        } else {
          emit(
            state.copyWith(
              status: CheckoutStatus.success,
              placing: false,
              order: order,
              paidTotal: payable,
              clearFailure: true,
            ),
          );
        }
        return null;
      },
    );
    return failure;
  }

  /// Pays the placed order again after a failed, cancelled or
  /// unconfirmed attempt: a fresh intention and a fresh
  /// `payments` row for the same order, so stock and the cart
  /// are never touched twice.
  Future<void> retryPayment() async {
    if (state.status != CheckoutStatus.payment ||
        _paying ||
        state.leavingPayment) {
      return;
    }
    await _payForOrder();
  }

  /// Re-reads the payment attempt without starting a new one,
  /// for the "still confirming" state: the webhook may simply
  /// be slower than the first poll.
  Future<void> checkPaymentAgain() async {
    if (state.status != CheckoutStatus.payment || _paying) return;
    _paying = true;
    try {
      emit(state.copyWith(paymentPhase: CheckoutPaymentPhase.verifying));
      final payment = await _pollPaymentState();
      if (isClosed) return;
      _settlePayment(payment, outcome: PaymentGatewayOutcome.pending);
    } finally {
      _paying = false;
    }
  }

  /// The customer is leaving the payment result screen
  /// (continue shopping, home, or back). Returns null when it
  /// is safe to navigate, or the failure to show while
  /// staying put.
  ///
  /// Failed, cancelled and unavailable attempts are
  /// definitively unpaid, so leaving abandons the order: one
  /// atomic RPC cancels it, restores stock and returns its
  /// items to the cart, exactly once, and the cart badge
  /// refreshes before navigation. A still-confirming payment
  /// is never cancelled by leaving — the webhook may settle
  /// it — so it only leaves with [forcePendingLeave] after
  /// the screen has warned the customer, and the order and
  /// cart stay as they are. Opening/verifying cannot leave
  /// at all yet.
  Future<Failure?> leavePayment({bool forcePendingLeave = false}) {
    if (state.status != CheckoutStatus.payment) return Future.value();
    final inFlight = _leaving;
    if (inFlight != null) return inFlight;
    final future = _leavePayment(forcePendingLeave: forcePendingLeave);
    _leaving = future;
    return future.whenComplete(() => _leaving = null);
  }

  Future<Failure?> _leavePayment({required bool forcePendingLeave}) async {
    final order = state.order;
    if (order == null) return null;
    switch (state.paymentPhase) {
      case CheckoutPaymentPhase.opening:
      case CheckoutPaymentPhase.verifying:
        return const PaymentStillConfirmingFailure();
      case CheckoutPaymentPhase.pending:
        return forcePendingLeave ? null : const PaymentStillConfirmingFailure();
      case CheckoutPaymentPhase.failed:
      case CheckoutPaymentPhase.cancelled:
      case CheckoutPaymentPhase.unavailable:
        break;
    }
    emit(state.copyWith(leavingPayment: true, clearFailure: true));
    final result = await _repository.abandonUnpaidOrder(order.id);
    if (isClosed) return null;
    return await result.fold(
      (failure) async {
        if (failure is PaymentAlreadyPaidFailure) {
          // The webhook settled while the screen showed a
          // failure: believe the table and show success
          // instead of leaving a paid order behind.
          final payment = await _pollPaymentState(attempts: 1);
          if (isClosed) return null;
          if (payment?.status == OrderPaymentStatus.paid) {
            _settlePayment(payment, outcome: PaymentGatewayOutcome.success);
            return failure;
          }
        }
        emit(state.copyWith(leavingPayment: false, failure: failure));
        return failure;
      },
      (_) async {
        // Items are back in the cart server-side; mirror that
        // in the app-wide cart (badge, tab) before navigating.
        await _cartCubit.refresh();
        if (!isClosed) emit(state.copyWith(leavingPayment: false));
        return null;
      },
    );
  }

  /// One payment attempt: create the session server-side, open
  /// the Paymob screen, then poll the `payments` table. The
  /// screen's own result never settles the order — only the
  /// webhook-written row does.
  Future<void> _payForOrder() async {
    final order = state.order;
    if (order == null || _paying) return;
    _paying = true;
    try {
      emit(
        state.copyWith(
          status: CheckoutStatus.payment,
          paymentPhase: CheckoutPaymentPhase.opening,
          clearFailure: true,
        ),
      );
      final gateway = _paymentGateway;
      if (gateway == null) {
        emit(
          state.copyWith(
            paymentPhase: CheckoutPaymentPhase.unavailable,
            failure: const PaymentUnavailableFailure(),
          ),
        );
        return;
      }
      final sessionResult = await _repository.createPaymentSession(order.id);
      if (isClosed) return;
      final session = sessionResult.fold((_) => null, (value) => value);
      if (session == null) {
        final failure = sessionResult.fold(
          (value) => value,
          (_) => const PaymentUnavailableFailure(),
        );
        // The order may already be paid (a late webhook from
        // an earlier attempt): believe the table over the
        // session error before calling payment unavailable.
        final payment = await _pollPaymentState(attempts: 1);
        if (isClosed) return;
        if (payment?.status == OrderPaymentStatus.paid) {
          _settlePayment(payment, outcome: PaymentGatewayOutcome.success);
          return;
        }
        emit(
          state.copyWith(
            paymentPhase: CheckoutPaymentPhase.unavailable,
            failure: failure,
          ),
        );
        return;
      }
      final outcome = await gateway.pay(session);
      if (isClosed) return;
      emit(state.copyWith(paymentPhase: CheckoutPaymentPhase.verifying));
      final payment = await _pollPaymentState();
      if (isClosed) return;
      _settlePayment(payment, outcome: outcome);
    } on Object {
      if (!isClosed) {
        emit(
          state.copyWith(
            paymentPhase: CheckoutPaymentPhase.unavailable,
            failure: const PaymentUnavailableFailure(),
          ),
        );
      }
    } finally {
      _paying = false;
    }
  }

  /// Reads the latest attempt until it settles or the poll
  /// budget runs out. A read failure is treated as "not
  /// settled yet" — the webhook, not this read, is the
  /// source of truth, and the next read may succeed.
  Future<OrderPayment?> _pollPaymentState({int? attempts}) async {
    final order = state.order;
    if (order == null) return null;
    final budget = attempts ?? pollAttempts;
    OrderPayment? latest;
    for (var attempt = 0; attempt < budget; attempt++) {
      if (attempt > 0 && pollInterval > Duration.zero) {
        await Future<void>.delayed(pollInterval);
      }
      if (isClosed) return latest;
      final result = await _repository.fetchPaymentState(order.id);
      latest = result.fold((_) => latest, (value) => value ?? latest);
      final status = latest?.status;
      if (status == OrderPaymentStatus.paid ||
          status == OrderPaymentStatus.failed ||
          status == OrderPaymentStatus.cancelled ||
          status == OrderPaymentStatus.refunded) {
        return latest;
      }
    }
    return latest;
  }

  /// Turns the polled attempt (and, only when it is still
  /// pending, how the payment screen closed) into the result
  /// screen's phase. Paid is the one road to success.
  void _settlePayment(
    OrderPayment? payment, {
    required PaymentGatewayOutcome outcome,
  }) {
    switch (payment?.status) {
      case OrderPaymentStatus.paid:
        emit(
          state.copyWith(
            status: CheckoutStatus.success,
            paidOnline: true,
            clearFailure: true,
          ),
        );
      case OrderPaymentStatus.failed:
      case OrderPaymentStatus.refunded:
        emit(state.copyWith(paymentPhase: CheckoutPaymentPhase.failed));
      case OrderPaymentStatus.cancelled:
        emit(state.copyWith(paymentPhase: CheckoutPaymentPhase.cancelled));
      case OrderPaymentStatus.pending:
      case null:
        emit(
          state.copyWith(
            paymentPhase: switch (outcome) {
              PaymentGatewayOutcome.cancelled => CheckoutPaymentPhase.cancelled,
              PaymentGatewayOutcome.failure => CheckoutPaymentPhase.failed,
              PaymentGatewayOutcome.success ||
              PaymentGatewayOutcome.pending => CheckoutPaymentPhase.pending,
            },
          ),
        );
    }
  }
}
