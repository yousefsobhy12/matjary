import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:matjary/features/cart/presentation/cubit/cart_state.dart';
import 'package:matjary/features/checkout/domain/entities/checkout.dart';
import 'package:matjary/features/checkout/domain/repositories/checkout_repository.dart';
import 'package:matjary/features/checkout/presentation/cubit/checkout_state.dart';

/// The checkout form's logic: load the governorate rates and
/// the saved address, track the picked governorate and map
/// pin, then save the address and place the cash-on-delivery
/// order through the `place_order` RPC.
///
/// The cart itself stays owned by the app-wide [CartCubit]:
/// checkout reads its lines, totals and applied promo, and
/// refreshes it after a placed order (the RPC emptied it
/// server-side). One cubit per checkout visit, like the
/// product page, so a half-filled form never leaks into the
/// next visit.
class CheckoutCubit extends Cubit<CheckoutState> {
  new(this._repository, this._cartCubit) : super(const CheckoutState());

  final CheckoutRepository _repository;
  final CartCubit _cartCubit;

  /// Loads the cart, then the rates and saved address together.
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
      _repository.fetchSavedAddress(),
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
    final saved = addressResult.fold((_) => null, (value) => value);
    final addressFailure = addressResult.fold((value) => value, (_) => null);
    if (addressFailure != null) {
      emit(
        state.copyWith(status: CheckoutStatus.error, failure: addressFailure),
      );
      return;
    }

    // Pre-select the saved governorate when it is still
    // deliverable, else the cheapest rate (Cairo/Giza first).
    final savedCode = saved?.governorateCode;
    final governorateCode =
        rates.any((rate) => rate.governorateCode == savedCode)
        ? savedCode
        : rates.first.governorateCode;
    emit(
      state.copyWith(
        status: CheckoutStatus.ready,
        rates: rates,
        savedAddress: saved,
        governorateCode: governorateCode,
        latitude: saved?.latitude,
        longitude: saved?.longitude,
        pinDropped: saved?.hasPin ?? false,
        clearFailure: true,
      ),
    );
  }

  /// Picks the delivery governorate; the shipping fee and the
  /// payable total follow it.
  void selectGovernorate(String governorateCode) {
    if (state.governorateCode == governorateCode) return;
    emit(state.copyWith(governorateCode: governorateCode));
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
    // updates this address instead of inserting another.
    emit(state.copyWith(savedAddress: saved));

    final promoCode = _cartCubit.state.promo?.code;
    final payable = state.totalsFor(_cartCubit.state.totals).total;
    final orderResult = await _repository.placeOrder(
      addressId: saved.id ?? '',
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
        emit(
          state.copyWith(
            status: CheckoutStatus.success,
            placing: false,
            order: order,
            paidTotal: payable,
            clearFailure: true,
          ),
        );
        // The RPC emptied the cart server-side; mirror that in
        // the app-wide cart (badge, tab) without blocking the
        // success screen on the reload.
        _cartCubit.removePromo();
        unawaited(_cartCubit.refresh());
        return null;
      },
    );
    return failure;
  }
}
