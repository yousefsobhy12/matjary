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
    this.savedAddress,
    this.failure,
    this.placeFailure,
    this.gate,
  }) : rates = rates ?? sampleRates;

  final bool configured;
  List<ShippingRate> rates;
  DeliveryAddress? savedAddress;

  /// When set, loads and address saves fail with this failure.
  Failure? failure;

  /// When set, only placing the order fails with this failure.
  Failure? placeFailure;

  /// When set, calls wait for it before answering, so tests can
  /// observe the loading and placing states.
  Future<void>? gate;

  int saveCalls = 0;
  int placeCalls = 0;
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
  Future<Either<Failure, DeliveryAddress>> saveAddress(
    DeliveryAddress address,
  ) async {
    saveCalls++;
    lastSavedAddress = address;
    final saved = DeliveryAddress(
      id: address.id ?? 'addr-new',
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
    if (result.isRight()) savedAddress = saved;
    return result;
  }

  @override
  Future<Either<Failure, PlacedOrder>> placeOrder({
    required String addressId,
    String? promoCode,
  }) async {
    placeCalls++;
    lastPlacedAddressId = addressId;
    lastPlacedPromoCode = promoCode;
    final gate = this.gate;
    if (gate != null) await gate;
    if (!configured) return const Left(ConfigurationFailure());
    final failure = placeFailure ?? this.failure;
    if (failure != null) return Left(failure);
    return const Right(PlacedOrder(id: '9f2c1a4b-1111-2222-3333-444455556666'));
  }
}
