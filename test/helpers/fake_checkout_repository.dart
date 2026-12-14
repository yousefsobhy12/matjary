import 'package:fpdart/fpdart.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/checkout/domain/entities/checkout.dart';
import 'package:matjary/features/checkout/domain/repositories/checkout_repository.dart';

/// In-memory checkout, so cubit and widget tests drive the
/// real screen without a live backend. Rates mirror the seeded
/// governorates (Cairo/Giza 50, Alexandria 65); placing an
/// order records its inputs instead of touching stock.
class FakeCheckoutRepository implements CheckoutRepository {
  new({
    this.configured = true,
    List<ShippingRate>? rates,
    DeliveryAddress? savedAddress,
    List<DeliveryAddress>? addresses,
    this.failure,
    this.placeFailure,
    this.gate,
    this.paymentFailure,
    this.abandonFailure,
    List<OrderPayment?>? paymentStates,
  }) : rates = rates ?? sampleRates,
       addresses = addresses ?? [?savedAddress?.copyWith(isDefault: true)],
       paymentStates = paymentStates ?? [];

  final bool configured;
  List<ShippingRate> rates;

  /// The account's address book, default first like the real
  /// repository returns it.
  List<DeliveryAddress> addresses;

  /// The default (or first) saved address, for tests written
  /// against the single-address checkout.
  DeliveryAddress? get savedAddress =>
      addresses.isEmpty ? null : addresses.first;

  set savedAddress(DeliveryAddress? address) {
    addresses = [?address];
  }

  /// When set, loads and address saves fail with this failure.
  Failure? failure;

  /// When set, only placing the order fails with this failure.
  Failure? placeFailure;

  /// When set, calls wait for it before answering, so tests can
  /// observe the loading and placing states.
  Future<void>? gate;

  /// When set, starting online payment fails with this.
  Failure? paymentFailure;

  /// Payment attempts the poll reads, in order; the last one
  /// repeats once the list runs out. Empty means no attempt
  /// row exists yet.
  final List<OrderPayment?> paymentStates;

  int saveCalls = 0;
  int placeCalls = 0;
  int createSessionCalls = 0;
  int abandonCalls = 0;
  String? lastAbandonedOrderId;

  /// When set, abandoning an unpaid order fails with this.
  Failure? abandonFailure;
  int fetchPaymentStateCalls = 0;
  CheckoutPaymentMethod? lastPlacedMethod;
  String? lastSessionOrderId;
  DeliveryAddress? lastSavedAddress;
  String? lastPlacedAddressId;
  String? lastPlacedPromoCode;

  static const sampleRates = [
    ShippingRate(
      governorateCode: 'cairo',
      nameAr: 'القاهرة',
      nameEn: 'Cairo',
      fee: 50,
      minDeliveryDays: 1,
      maxDeliveryDays: 2,
    ),
    ShippingRate(
      governorateCode: 'giza',
      nameAr: 'الجيزة',
      nameEn: 'Giza',
      fee: 50,
      minDeliveryDays: 1,
      maxDeliveryDays: 2,
    ),
    ShippingRate(
      governorateCode: 'alexandria',
      nameAr: 'الإسكندرية',
      nameEn: 'Alexandria',
      fee: 65,
      minDeliveryDays: 2,
      maxDeliveryDays: 3,
    ),
  ];

  static const sampleAddress = DeliveryAddress(
    id: 'addr-1',
    label: 'Home',
    isDefault: true,
    recipientName: 'Demo Customer',
    phone: '01012345678',
    governorateCode: 'alexandria',
    city: 'Smouha',
    street: 'Victor Emmanuel',
    building: '12',
    latitude: 31.2156,
    longitude: 29.9553,
  );

  @override
  bool get isConfigured => configured;

  Future<Either<Failure, T>> _result<T>(T value) async {
    final gate = this.gate;
    if (gate != null) await gate;
    if (!configured) return const Left(ConfigurationFailure());
    final failure = this.failure;
    if (failure != null) return Left(failure);
    return Right(value);
  }

  @override
  Future<Either<Failure, List<ShippingRate>>> fetchShippingRates() {
    return _result(List.of(rates));
  }

  @override
  Future<Either<Failure, DeliveryAddress?>> fetchSavedAddress() {
    return _result(savedAddress);
  }

  @override
  Future<Either<Failure, List<DeliveryAddress>>> fetchAddresses() {
    return _result(List.of(addresses));
  }

  @override
  Future<Either<Failure, DeliveryAddress>> saveAddress(
    DeliveryAddress address,
  ) async {
    saveCalls++;
    lastSavedAddress = address;
    final isFirst = addresses.isEmpty;
    final makeDefault = address.isDefault || isFirst;
    final saved = DeliveryAddress(
      id: address.id ?? 'addr-new-$saveCalls',
      label: address.label,
      isDefault: makeDefault,
      recipientName: address.recipientName,
      phone: address.phone,
      governorateCode: address.governorateCode,
      city: address.city,
      street: address.street,
      building: address.building,
      floor: address.floor,
      apartment: address.apartment,
      notes: address.notes,
      latitude: address.latitude,
      longitude: address.longitude,
    );
    final result = await _result(saved);
    if (result.isRight()) {
      addresses = [
        if (makeDefault)
          for (final other in addresses)
            if (other.id != saved.id) other.copyWith(isDefault: false),
        if (!makeDefault)
          for (final other in addresses)
            if (other.id != saved.id) other,
        saved,
      ]..sort((a, b) => (b.isDefault ? 1 : 0) - (a.isDefault ? 1 : 0));
    }
    return result;
  }

  @override
  Future<Either<Failure, void>> deleteAddress(String addressId) async {
    final result = await _result<void>(null);
    if (result.isRight()) {
      final wasDefault = addresses.any(
        (address) => address.id == addressId && address.isDefault,
      );
      addresses = [
        for (final address in addresses)
          if (address.id != addressId) address,
      ];
      if (wasDefault && addresses.isNotEmpty) {
        addresses = [
          addresses.first.copyWith(isDefault: true),
          ...addresses.skip(1),
        ];
      }
    }
    return result;
  }

  @override
  Future<Either<Failure, void>> setDefaultAddress(String addressId) async {
    final result = await _result<void>(null);
    if (result.isRight()) {
      addresses = [
        for (final address in addresses)
          address.copyWith(isDefault: address.id == addressId),
      ]..sort((a, b) => (b.isDefault ? 1 : 0) - (a.isDefault ? 1 : 0));
    }
    return result;
  }

  @override
  Future<Either<Failure, PlacedOrder>> placeOrder({
    required String addressId,
    required CheckoutPaymentMethod method,
    String? promoCode,
  }) async {
    placeCalls++;
    lastPlacedAddressId = addressId;
    lastPlacedPromoCode = promoCode;
    lastPlacedMethod = method;
    final gate = this.gate;
    if (gate != null) await gate;
    if (!configured) return const Left(ConfigurationFailure());
    final failure = placeFailure ?? this.failure;
    if (failure != null) return Left(failure);
    return const Right(PlacedOrder(id: '9f2c1a4b-1111-2222-3333-444455556666'));
  }

  @override
  Future<Either<Failure, PaymentSession>> createPaymentSession(
    String orderId,
  ) async {
    createSessionCalls++;
    lastSessionOrderId = orderId;
    final gate = this.gate;
    if (gate != null) await gate;
    if (!configured) return const Left(ConfigurationFailure());
    final failure = paymentFailure ?? this.failure;
    if (failure != null) return Left(failure);
    return const Right(
      PaymentSession(publicKey: 'pk_test_fake', clientSecret: 'csk_fake'),
    );
  }

  @override
  Future<Either<Failure, OrderPayment?>> fetchPaymentState(
    String orderId,
  ) async {
    fetchPaymentStateCalls++;
    if (!configured) return const Left(ConfigurationFailure());
    if (paymentStates.isEmpty) return const Right(null);
    final index = fetchPaymentStateCalls - 1;
    final state = index < paymentStates.length
        ? paymentStates[index]
        : paymentStates.last;
    return Right(state);
  }

  @override
  Future<Either<Failure, bool>> abandonUnpaidOrder(String orderId) async {
    abandonCalls++;
    lastAbandonedOrderId = orderId;
    final gate = this.gate;
    if (gate != null) await gate;
    if (!configured) return const Left(ConfigurationFailure());
    final failure = abandonFailure ?? this.failure;
    if (failure != null) return Left(failure);
    return const Right(true);
  }
}
