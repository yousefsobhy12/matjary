import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/checkout/data/datasources/checkout_remote_data_source.dart';
import 'package:matjary/features/checkout/data/repositories/checkout_repository_impl.dart';
import 'package:matjary/features/checkout/domain/entities/checkout.dart';

class _FakeCheckoutDataSource implements CheckoutRemoteDataSource {
  bool signedIn = true;
  bool throwError = false;
  String? placeOrderCode;
  String? lastAddressId;
  String? lastPromoCode;

  static const rate = ShippingRate(
    governorateCode: 'cairo',
    nameAr: 'القاهرة',
    nameEn: 'Cairo',
    fee: 50,
    minDeliveryDays: 1,
    maxDeliveryDays: 2,
  );

  static const address = DeliveryAddress(
    id: 'addr-1',
    recipientName: 'Yousef Sobhy',
    phone: '01012345678',
    governorateCode: 'cairo',
    city: 'Nasr City',
    street: 'Abbas El Akkad',
  );

  @override
  Future<List<ShippingRate>> fetchShippingRates() async {
    _throwIfNeeded();
    return const [rate];
  }

  @override
  Future<DeliveryAddress?> fetchSavedAddress() async {
    _throwIfNeeded();
    return address;
  }

  @override
  Future<DeliveryAddress> saveAddress(DeliveryAddress address) async {
    _throwIfNeeded();
    return address;
  }

  @override
  Future<PlacedOrder> placeOrder({
    required String addressId,
    String? promoCode,
  }) async {
    _throwIfNeeded();
    lastAddressId = addressId;
    lastPromoCode = promoCode;
    final code = placeOrderCode;
    if (code != null) throw PlaceOrderException(code);
    return const PlacedOrder(id: 'order-1');
  }

  void _throwIfNeeded() {
    if (!signedIn) throw const CheckoutNotSignedInException();
    if (throwError) throw StateError('boom');
  }
}

void main() {
  group('CheckoutRepositoryImpl', () {
    late _FakeCheckoutDataSource dataSource;
    late CheckoutRepositoryImpl repository;

    setUp(() {
      dataSource = _FakeCheckoutDataSource();
      repository = CheckoutRepositoryImpl(dataSource);
    });

    test('without defines every call is a configuration failure', () async {
      final unconfigured = CheckoutRepositoryImpl(null);

      expect(unconfigured.isConfigured, isFalse);
      expect(
        await unconfigured.fetchShippingRates(),
        const Left<Failure, List<ShippingRate>>(ConfigurationFailure()),
      );
      expect(
        await unconfigured.placeOrder(addressId: 'addr-1'),
        const Left<Failure, PlacedOrder>(ConfigurationFailure()),
      );
    });

    test('rates, saved address and order pass through', () async {
      expect(repository.isConfigured, isTrue);
      expect(
        await repository.fetchShippingRates(),
        const Right<Failure, List<ShippingRate>>([
          _FakeCheckoutDataSource.rate,
        ]),
      );
      expect(
        await repository.fetchSavedAddress(),
        const Right<Failure, DeliveryAddress?>(_FakeCheckoutDataSource.address),
      );

      final placed = await repository.placeOrder(
        addressId: 'addr-1',
        promoCode: 'WELCOME10',
      );
      expect(
        placed,
        const Right<Failure, PlacedOrder>(PlacedOrder(id: 'order-1')),
      );
      expect(dataSource.lastAddressId, 'addr-1');
      expect(dataSource.lastPromoCode, 'WELCOME10');
    });

    test('no session is a session-expired failure', () async {
      dataSource.signedIn = false;

      expect(
        await repository.fetchSavedAddress(),
        const Left<Failure, DeliveryAddress?>(SessionExpiredFailure()),
      );
    });

    test('unknown errors never leak the raw message', () async {
      dataSource.throwError = true;

      expect(
        await repository.fetchShippingRates(),
        const Left<Failure, List<ShippingRate>>(UnexpectedFailure()),
      );
    });

    group('place_order codes map to typed failures', () {
      final cases = <String, Failure>{
        'not_authenticated': const SessionExpiredFailure(),
        'address_not_found': const AddressNotFoundFailure(),
        'cart_empty': const EmptyCartFailure(),
        'insufficient_stock': const InsufficientStockFailure(),
        'product_unavailable': const ProductUnavailableFailure(),
        'invalid_variant': const ProductUnavailableFailure(),
        'invalid_promo_code': const InvalidPromoFailure(),
        'shipping_unavailable': const ShippingUnavailableFailure(),
        'something_new': const ServerFailure(),
      };

      for (final entry in cases.entries) {
        test(entry.key, () async {
          dataSource.placeOrderCode = entry.key;

          expect(
            await repository.placeOrder(addressId: 'addr-1'),
            Left<Failure, PlacedOrder>(entry.value),
          );
        });
      }
    });
  });
}
