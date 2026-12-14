import 'package:equatable/equatable.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/checkout/domain/entities/checkout.dart';

enum AddressesStatus { loading, ready, error }

/// One-off outcomes the address book announces with a snackbar.
enum AddressesNotice { saved, deleted, defaultUpdated }

class AddressesState extends Equatable {
  const new({
    this.status = AddressesStatus.loading,
    this.addresses = const [],
    this.rates = const [],
    this.busyAddressId,
    this.saving = false,
    this.failure,
    this.notice,
  });

  final AddressesStatus status;

  /// The saved addresses, default first.
  final List<DeliveryAddress> addresses;

  /// Governorate rates, for the address form's picker and the
  /// cards' governorate names.
  final List<ShippingRate> rates;

  /// The address a delete/set-default is in flight for; its
  /// actions stay inert meanwhile.
  final String? busyAddressId;

  /// An add/edit save is in flight.
  final bool saving;

  final Failure? failure;
  final AddressesNotice? notice;

  AddressesState copyWith({
    AddressesStatus? status,
    List<DeliveryAddress>? addresses,
    List<ShippingRate>? rates,
    String? busyAddressId,
    bool? saving,
    Failure? failure,
    AddressesNotice? notice,
    bool clearBusy = false,
    bool clearFailure = false,
    bool clearNotice = false,
  }) {
    return AddressesState(
      status: status ?? this.status,
      addresses: addresses ?? this.addresses,
      rates: rates ?? this.rates,
      busyAddressId: clearBusy ? null : busyAddressId ?? this.busyAddressId,
      saving: saving ?? this.saving,
      failure: clearFailure ? null : failure ?? this.failure,
      notice: clearNotice ? null : notice ?? this.notice,
    );
  }

  @override
  List<Object?> get props => [
    status,
    addresses,
    rates,
    busyAddressId,
    saving,
    failure,
    notice,
  ];
}
