import 'package:flutter_test/flutter_test.dart';
import 'package:matjary/features/checkout/domain/entities/checkout.dart';
import 'package:matjary/features/orders/data/models/order_models.dart';
import 'package:matjary/features/orders/domain/entities/order.dart';

String _imageUrl(String path) => 'https://images.test/$path';

Map<String, dynamic> _summaryRow() {
  return {
    'id': '4d5f6648-1234-5678-9abc-def012345678',
    'status': 'shipped',
    'payment_method': 'card',
    'total': '1250.50',
    'placed_at': '2026-12-14T01:30:00.000Z',
    'order_items': [
      {'quantity': 2, 'product_image_path': 'products/a/1.webp'},
      {'quantity': 1, 'product_image_path': 'products/b/1.webp'},
      {'quantity': 3, 'product_image_path': null},
      {'quantity': 1, 'product_image_path': 'products/c/1.webp'},
      {'quantity': 1, 'product_image_path': 'products/d/1.webp'},
    ],
    'payments': [
      {'status': 'failed', 'created_at': '2026-12-14T01:31:00.000Z'},
      {'status': 'paid', 'created_at': '2026-12-14T01:33:00.000Z'},
    ],
  };
}

void main() {
  group('orderSummaryFromRow', () {
    test('parses status, money, item count and thumbnails', () {
      final summary = orderSummaryFromRow(
        _summaryRow(),
        imageUrlFor: _imageUrl,
      );

      expect(summary.shortId, '4D5F6648');
      expect(summary.status, OrderStatus.shipped);
      expect(summary.paymentMethod, CheckoutPaymentMethod.card);
      expect(summary.paymentStatus, OrderPaymentStatus.paid);
      expect(summary.total, 1250.50);
      expect(summary.itemCount, 8);
      // At most three thumbnails, null snapshots skipped.
      expect(summary.thumbnailUrls, [
        'https://images.test/products/a/1.webp',
        'https://images.test/products/b/1.webp',
        'https://images.test/products/c/1.webp',
      ]);
      expect(summary.isCancellable, isFalse);
    });

    test('a pending cash order is cancellable', () {
      final row = _summaryRow()
        ..['status'] = 'pending'
        ..['payment_method'] = 'cash_on_delivery'
        ..['payments'] = [
          {'status': 'pending', 'created_at': '2026-12-14T01:31:00.000Z'},
        ];

      final summary = orderSummaryFromRow(row, imageUrlFor: _imageUrl);

      expect(summary.isCancellable, isTrue);
      expect(summary.paymentStatus, OrderPaymentStatus.pending);
    });

    test('unknown enum values fall back instead of crashing', () {
      final row = _summaryRow()
        ..['status'] = 'teleported'
        ..['payment_method'] = 'barter'
        ..['payments'] = <dynamic>[];

      final summary = orderSummaryFromRow(row, imageUrlFor: _imageUrl);

      expect(summary.status, OrderStatus.pending);
      expect(summary.paymentMethod, CheckoutPaymentMethod.cashOnDelivery);
      expect(summary.paymentStatus, isNull);
    });
  });

  group('latestPaymentStatus', () {
    test('a paid attempt wins over an older failure', () {
      expect(
        latestPaymentStatus([
          {'status': 'failed', 'created_at': '2026-12-14T01:00:00Z'},
          {'status': 'paid', 'created_at': '2026-12-14T01:05:00Z'},
        ]),
        OrderPaymentStatus.paid,
      );
    });

    test('otherwise the newest attempt is the truth', () {
      expect(
        latestPaymentStatus([
          {'status': 'pending', 'created_at': '2026-12-14T01:00:00Z'},
          {'status': 'failed', 'created_at': '2026-12-14T01:05:00Z'},
        ]),
        OrderPaymentStatus.failed,
      );
    });

    test('a refund after payment is the truth', () {
      expect(
        latestPaymentStatus([
          {'status': 'paid', 'created_at': '2026-12-14T01:00:00Z'},
          {'status': 'refunded', 'created_at': '2026-12-14T02:00:00Z'},
        ]),
        OrderPaymentStatus.refunded,
      );
    });

    test('no attempts means no payment status yet', () {
      expect(latestPaymentStatus(const []), isNull);
      expect(latestPaymentStatus(null), isNull);
    });
  });

  group('orderDetailsFromRow', () {
    test('parses snapshots, money, address pin and tracking', () {
      final details = orderDetailsFromRow({
        'id': 'order-1',
        'status': 'preparing',
        'payment_method': 'cash_on_delivery',
        'subtotal': 1000,
        'discount_amount': '100.00',
        'shipping_fee': 50,
        'total': 950,
        'promo_code': 'WELCOME10',
        'notes': 'Call on arrival',
        'placed_at': '2026-12-14T01:30:00.000Z',
        'shipping_address': {
          'recipient_name': 'Demo Customer',
          'phone': '01012345678',
          'governorate_name_ar': 'القاهرة',
          'governorate_name_en': 'Cairo',
          'city': 'Nasr City',
          'street': 'Abbas El Akkad',
          'building': '12',
          'floor': null,
          'apartment': '5',
          'latitude': 30.06,
          'longitude': '31.25',
        },
        'order_items': [
          {
            'product_name_ar': 'حذاء',
            'product_name_en': 'Shoes',
            'variant_label_ar': '42 / أسود',
            'variant_label_en': '42 / Black',
            'unit_price': '500.00',
            'quantity': 2,
            'line_total': 1000,
            'product_image_path': 'products/shoes/1.webp',
          },
        ],
        'payments': [
          {'status': 'pending', 'created_at': '2026-12-14T01:30:00Z'},
        ],
        'delivery_tracking': {
          'status': 'preparing',
          'courier_name': 'أحمد سامي',
          'courier_phone': '01000000000',
          'latitude': '30.088000',
          'longitude': 31.226,
          'estimated_delivery_at': '2026-12-14T02:15:00.000Z',
        },
      }, imageUrlFor: _imageUrl);

      expect(details.status, OrderStatus.preparing);
      expect(details.subtotal, 1000);
      expect(details.discountAmount, 100);
      expect(details.shippingFee, 50);
      expect(details.total, 950);
      expect(details.promoCode, 'WELCOME10');
      expect(details.itemCount, 2);
      expect(details.items.single.nameFor(isArabic: true), 'حذاء');
      expect(
        details.items.single.variantLabelFor(isArabic: false),
        '42 / Black',
      );
      expect(
        details.items.single.imageUrl,
        'https://images.test/products/shoes/1.webp',
      );
      expect(details.address.hasPin, isTrue);
      expect(details.address.latitude, 30.06);
      expect(details.address.longitude, 31.25);
      expect(details.address.governorateNameFor(isArabic: false), 'Cairo');
      expect(details.tracking?.status, DeliveryStatus.preparing);
      expect(details.tracking?.hasCourierPosition, isTrue);
      expect(details.tracking?.courierName, 'أحمد سامي');
      expect(details.canSimulateDelivery, isTrue);
    });

    test('tracking embedded as a list parses too', () {
      final tracking = deliveryTrackingFromRow([
        {'status': 'on_the_way', 'latitude': 30.1, 'longitude': 31.2},
      ]);

      expect(tracking?.status, DeliveryStatus.onTheWay);
      expect(deliveryTrackingFromRow(const []), isNull);
      expect(deliveryTrackingFromRow(null), isNull);
    });
  });

  group('OrderDetails.canSimulateDelivery', () {
    OrderDetails details({
      required OrderStatus status,
      required CheckoutPaymentMethod method,
      OrderPaymentStatus? paymentStatus,
    }) {
      return OrderDetails(
        id: 'order-1',
        status: status,
        paymentMethod: method,
        paymentStatus: paymentStatus,
        subtotal: 100,
        discountAmount: 0,
        shippingFee: 50,
        total: 150,
        placedAt: DateTime(2026, 12, 14),
        address: const OrderAddressSnapshot(
          recipientName: 'Demo',
          phone: '01012345678',
          city: 'Nasr City',
          street: 'Abbas El Akkad',
        ),
        items: const [],
      );
    }

    test('pending cash can simulate, unpaid online cannot', () {
      expect(
        details(
          status: OrderStatus.pending,
          method: CheckoutPaymentMethod.cashOnDelivery,
          paymentStatus: OrderPaymentStatus.pending,
        ).canSimulateDelivery,
        isTrue,
      );
      expect(
        details(
          status: OrderStatus.pending,
          method: CheckoutPaymentMethod.card,
          paymentStatus: OrderPaymentStatus.failed,
        ).canSimulateDelivery,
        isFalse,
      );
      expect(
        details(
          status: OrderStatus.pending,
          method: CheckoutPaymentMethod.card,
          paymentStatus: OrderPaymentStatus.paid,
        ).canSimulateDelivery,
        isTrue,
      );
    });

    test('moving orders can, finished orders cannot', () {
      for (final status in [
        OrderStatus.confirmed,
        OrderStatus.preparing,
        OrderStatus.shipped,
      ]) {
        expect(
          details(
            status: status,
            method: CheckoutPaymentMethod.card,
            paymentStatus: OrderPaymentStatus.paid,
          ).canSimulateDelivery,
          isTrue,
          reason: '$status',
        );
      }
      for (final status in [OrderStatus.delivered, OrderStatus.cancelled]) {
        expect(
          details(
            status: status,
            method: CheckoutPaymentMethod.cashOnDelivery,
          ).canSimulateDelivery,
          isFalse,
          reason: '$status',
        );
      }
    });
  });

  group('simulationStatusFromJson', () {
    test('reads the new order status', () {
      expect(
        simulationStatusFromJson({'order_status': 'shipped'}),
        OrderStatus.shipped,
      );
      expect(simulationStatusFromJson(null), OrderStatus.pending);
      expect(
        simulationStatusFromJson({'order_status': '???'}),
        OrderStatus.pending,
      );
    });
  });
}
