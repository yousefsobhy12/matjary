import 'package:flutter_test/flutter_test.dart';
import 'package:matjary/features/checkout/data/models/checkout_models.dart';
import 'package:matjary/features/checkout/domain/entities/checkout.dart';

void main() {
  group('shippingRateFromRow', () {
    test('parses a seeded governorate row', () {
      final rate = shippingRateFromRow({
        'governorate_code': 'cairo',
        'name_ar': 'القاهرة',
        'name_en': 'Cairo',
        'fee': '50.00',
        'min_delivery_days': 1,
        'max_delivery_days': 2,
      });

      expect(rate.governorateCode, 'cairo');
      expect(rate.nameFor(isArabic: true), 'القاهرة');
      expect(rate.nameFor(isArabic: false), 'Cairo');
      expect(rate.fee, 50);
      expect(rate.minDeliveryDays, 1);
      expect(rate.maxDeliveryDays, 2);
    });

    test('numeric fees parse as numbers too', () {
      final rate = shippingRateFromRow({
        'governorate_code': 'aswan',
        'name_ar': 'أسوان',
        'name_en': 'Aswan',
        'fee': 120,
        'min_delivery_days': 4,
        'max_delivery_days': 6,
      });

      expect(rate.fee, 120);
    });
  });

  group('deliveryAddress rows', () {
    test('parses a saved address with its pin', () {
      final address = deliveryAddressFromRow({
        'id': 'addr-1',
        'recipient_name': 'Yousef Sobhy',
        'phone': '01012345678',
        'governorate_code': 'cairo',
        'city': 'Nasr City',
        'street': 'Abbas El Akkad',
        'building': '12',
        'floor': null,
        'apartment': '  ',
        'notes': 'Call on arrival',
        'latitude': '30.051100',
        'longitude': 31.3656,
      });

      expect(address.id, 'addr-1');
      expect(address.building, '12');
      expect(address.floor, isNull);
      expect(address.apartment, isNull);
      expect(address.hasPin, isTrue);
      expect(address.latitude, closeTo(30.0511, 0.000001));
    });

    test('writes trimmed values and nulls for empty optionals', () {
      const address = DeliveryAddress(
        recipientName: '  Yousef Sobhy ',
        phone: ' 01012345678 ',
        governorateCode: 'giza',
        city: ' Dokki ',
        street: ' Tahrir St ',
        building: ' ',
        latitude: 30.038,
        longitude: 31.212,
      );

      final row = deliveryAddressToRow(address);

      expect(row['recipient_name'], 'Yousef Sobhy');
      expect(row['phone'], '01012345678');
      expect(row['city'], 'Dokki');
      expect(row['building'], isNull);
      expect(row['floor'], isNull);
      expect(row['latitude'], 30.038);
      // The session-owned columns are the data source's job.
      expect(row.containsKey('user_id'), isFalse);
      expect(row.containsKey('is_default'), isFalse);
    });
  });

  group('PlacedOrder', () {
    test('short id is the first uuid block, upper-cased', () {
      const order = PlacedOrder(id: '9f2c1a4b-1111-2222-3333-444455556666');

      expect(order.shortId, '9F2C1A4B');
    });
  });

  group('paymentSessionFromJson', () {
    test('parses the Edge Function session answer', () {
      final session = paymentSessionFromJson({
        'public_key': 'pk_test_fake',
        'client_secret': 'csk_fake',
        'ignored': true,
      });
      expect(session?.publicKey, 'pk_test_fake');
      expect(session?.clientSecret, 'csk_fake');
    });

    test('a partial answer is no session', () {
      expect(paymentSessionFromJson({'public_key': 'pk'}), isNull);
      expect(paymentSessionFromJson({}), isNull);
    });
  });

  group('orderPaymentFromRow', () {
    test('parses a paid card attempt', () {
      final payment = orderPaymentFromRow({
        'status': 'paid',
        'method': 'card',
        'amount': '54850.00',
      });
      expect(payment.status, OrderPaymentStatus.paid);
      expect(payment.method, CheckoutPaymentMethod.card);
      expect(payment.amount, 54850);
    });

    test('unknown values read as pending, never crash the poll', () {
      final payment = orderPaymentFromRow({
        'status': 'something_new',
        'method': 'something_new',
        'amount': null,
      });
      expect(payment.status, OrderPaymentStatus.pending);
      expect(payment.method, CheckoutPaymentMethod.cashOnDelivery);
    });
  });
}
