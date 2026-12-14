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
  CheckoutPaymentMethod? lastMethod;
  String? paymentCode;
  String? abandonCode;
  String? lastAbandonedOrderId;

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
  Future<List<DeliveryAddress>> fetchAddresses() async {
    _throwIfNeeded();
    return const [address];
  }

  @override
  Future<DeliveryAddress> saveAddress(DeliveryAddress address) async {
    _throwIfNeeded();
    return address;
  }

  bool addressGone = false;

  @override
  Future<void> deleteAddress(String addressId) async {
    _throwIfNeeded();
    if (addressGone) throw const AddressNotFoundException();
  }

  @override
  Future<void> setDefaultAddress(String addressId) async {
    _throwIfNeeded();
    if (addressGone) throw const AddressNotFoundException();
  }

  @override
  Future<PlacedOrder> placeOrder({
    required String addressId,
    required CheckoutPaymentMethod method,
    String? promoCode,
  }) async {
    _throwIfNeeded();
    lastAddressId = addressId;
    lastPromoCode = promoCode;
    lastMethod = method;
    final code = placeOrderCode;
    if (code != null) throw PlaceOrderException(code);
    return const PlacedOrder(id: 'order-1');
  }

  @override
  Future<PaymentSession> createPaymentSession(String orderId) async {
    _throwIfNeeded();
    final code = paymentCode;
    if (code != null) throw PaymentSessionException(code);
    return const PaymentSession(
      publicKey: 'pk_test_fake',
      clientSecret: 'csk_fake',
    );
  }

  @override
  Future<OrderPayment?> fetchPaymentState(String orderId) async {
    _throwIfNeeded();
    return const OrderPayment(
      status: OrderPaymentStatus.paid,
      method: CheckoutPaymentMethod.card,
      amount: 100,
    );
  }

  @override
  Future<bool> abandonUnpaidOrder(String orderId) async {
    _throwIfNeeded();
    lastAbandonedOrderId = orderId;
    final code = abandonCode;
    if (code != null) throw PlaceOrderException(code);
    return true;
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
        await unconfigured.placeOrder(
          addressId: 'addr-1',
          method: CheckoutPaymentMethod.cashOnDelivery,
        ),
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
        method: CheckoutPaymentMethod.card,
        promoCode: 'WELCOME10',
      );
      expect(
        placed,
        const Right<Failure, PlacedOrder>(PlacedOrder(id: 'order-1')),
      );
      expect(dataSource.lastAddressId, 'addr-1');
      expect(dataSource.lastPromoCode, 'WELCOME10');
      expect(dataSource.lastMethod, CheckoutPaymentMethod.card);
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
            await repository.placeOrder(
              addressId: 'addr-1',
              method: CheckoutPaymentMethod.cashOnDelivery,
            ),
            Left<Failure, PlacedOrder>(entry.value),
          );
        });
      }
    });
    group('payment session', () {
      test('session and payment state pass through', () async {
        expect(
          await repository.createPaymentSession('order-1'),
          const Right<Failure, PaymentSession>(
            PaymentSession(publicKey: 'pk_test_fake', clientSecret: 'csk_fake'),
          ),
        );
        expect(
          await repository.fetchPaymentState('order-1'),
          const Right<Failure, OrderPayment?>(
            OrderPayment(
              status: OrderPaymentStatus.paid,
              method: CheckoutPaymentMethod.card,
              amount: 100,
            ),
          ),
        );
      });

      test('function codes map to typed failures', () async {
        final cases = <String, Failure>{
          'not_authenticated': const SessionExpiredFailure(),
          'order_not_found': const NotFoundFailure(),
          'payment_not_configured': const PaymentUnavailableFailure(),
          'order_not_payable': const PaymentUnavailableFailure(),
          'provider_error': const PaymentUnavailableFailure(),
        };
        for (final entry in cases.entries) {
          dataSource.paymentCode = entry.key;
          expect(
            await repository.createPaymentSession('order-1'),
            Left<Failure, PaymentSession>(entry.value),
            reason: entry.key,
          );
        }
      });
    });
    test('abandon passes through and maps already-paid', () async {
      expect(
        await repository.abandonUnpaidOrder('order-1'),
        const Right<Failure, bool>(true),
      );
      expect(dataSource.lastAbandonedOrderId, 'order-1');

      dataSource.abandonCode = 'order_already_paid';
      expect(
        await repository.abandonUnpaidOrder('order-1'),
        const Left<Failure, bool>(PaymentAlreadyPaidFailure()),
      );

      dataSource.abandonCode = 'order_not_found';
      expect(
        await repository.abandonUnpaidOrder('order-1'),
        const Left<Failure, bool>(NotFoundFailure()),
      );
    });
  });
}
