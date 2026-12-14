import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/checkout/domain/entities/checkout.dart';
import 'package:matjary/features/checkout/domain/repositories/checkout_repository.dart';
import 'package:matjary/features/profile/presentation/cubit/addresses_state.dart';

/// The profile address book: list, add, edit, delete and
/// set-default over the same `addresses` rows checkout picks
/// from (the checkout repository owns them for both).
///
/// Every mutation re-reads the list afterwards, so what the
/// customer sees is what the backend stored — including the
/// default promotion when the default address is deleted.
/// One cubit per visit, like orders.
class AddressesCubit extends Cubit<AddressesState> {
  new(this._repository) : super(const AddressesState());

  final CheckoutRepository _repository;

  Future<void> load() async {
    emit(
      state.copyWith(
        status: AddressesStatus.loading,
        clearFailure: true,
        clearNotice: true,
      ),
    );
    final (ratesResult, addressesResult) = await (
      _repository.fetchShippingRates(),
      _repository.fetchAddresses(),
    ).wait;
    if (isClosed) return;
    final failure =
        ratesResult.fold<Failure?>((value) => value, (_) => null) ??
        addressesResult.fold<Failure?>((value) => value, (_) => null);
    if (failure != null) {
      emit(state.copyWith(status: AddressesStatus.error, failure: failure));
      return;
    }
    emit(
      state.copyWith(
        status: AddressesStatus.ready,
        rates: ratesResult.fold((_) => const [], (value) => value),
        addresses: addressesResult.fold((_) => const [], (value) => value),
        clearFailure: true,
      ),
    );
  }

  /// Adds a new address or saves an edit. Returns true when
  /// stored, so the form page can close; the failure (if any)
  /// is in state for the snackbar.
  Future<bool> saveAddress(DeliveryAddress address) async {
    if (state.saving) return false;
    emit(state.copyWith(saving: true, clearFailure: true, clearNotice: true));
    final result = await _repository.saveAddress(address);
    if (isClosed) return false;
    return await result.fold(
      (failure) {
        emit(state.copyWith(saving: false, failure: failure));
        return false;
      },
      (_) async {
        await _reload();
        if (!isClosed) {
          emit(state.copyWith(saving: false, notice: AddressesNotice.saved));
        }
        return true;
      },
    );
  }

  Future<void> deleteAddress(String addressId) async {
    if (state.busyAddressId != null) return;
    emit(
      state.copyWith(
        busyAddressId: addressId,
        clearFailure: true,
        clearNotice: true,
      ),
    );
    final result = await _repository.deleteAddress(addressId);
    if (isClosed) return;
    await result.fold(
      (failure) async =>
          emit(state.copyWith(clearBusy: true, failure: failure)),
      (_) async {
        await _reload();
        if (!isClosed) {
          emit(
            state.copyWith(clearBusy: true, notice: AddressesNotice.deleted),
          );
        }
      },
    );
  }

  Future<void> setDefaultAddress(String addressId) async {
    if (state.busyAddressId != null) return;
    emit(
      state.copyWith(
        busyAddressId: addressId,
        clearFailure: true,
        clearNotice: true,
      ),
    );
    final result = await _repository.setDefaultAddress(addressId);
    if (isClosed) return;
    await result.fold(
      (failure) async =>
          emit(state.copyWith(clearBusy: true, failure: failure)),
      (_) async {
        await _reload();
        if (!isClosed) {
          emit(
            state.copyWith(
              clearBusy: true,
              notice: AddressesNotice.defaultUpdated,
            ),
          );
        }
      },
    );
  }

  /// Re-reads the list after a mutation, keeping the current
  /// list on screen if the re-read itself fails (the mutation
  /// already landed; the next visit will show it).
  Future<void> _reload() async {
    final result = await _repository.fetchAddresses();
    if (isClosed) return;
    result.fold((_) {}, (addresses) {
      emit(state.copyWith(status: AddressesStatus.ready, addresses: addresses));
    });
  }
}
