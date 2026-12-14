import 'package:matjary/features/checkout/domain/entities/checkout.dart';
import 'package:matjary/features/orders/domain/entities/order.dart';

/// Row parsing for the orders tables. Kept apart from the
/// Supabase data source so the shapes are testable without a
/// live backend. Numeric columns arrive as `num` or as
/// strings (Postgres `numeric` through PostgREST), so every
/// amount goes through [_asDouble]. Unknown enum values fall
/// back to the safest reading (pending) instead of crashing
/// the history: the next realtime refresh corrects them.

double _asDouble(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0;
  return 0;
}

double? _asDoubleOrNull(Object? value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

int _asInt(Object? value) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

String? _asStringOrNull(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

DateTime _asDateTime(Object? value) {
  if (value is String) {
    return DateTime.tryParse(value)?.toLocal() ?? DateTime.now();
  }
  return DateTime.now();
}

DateTime? _asDateTimeOrNull(Object? value) {
  if (value is String) return DateTime.tryParse(value)?.toLocal();
  return null;
}

List<Map<String, dynamic>> _asRows(Object? value) {
  if (value is List) {
    return [
      for (final row in value)
        if (row is Map) Map<String, dynamic>.from(row),
    ];
  }
  if (value is Map) return [Map<String, dynamic>.from(value)];
  return const [];
}

OrderPaymentStatus? _paymentStatusFromDbValue(String? value) {
  return switch (value) {
    'pending' => OrderPaymentStatus.pending,
    'paid' => OrderPaymentStatus.paid,
    'failed' => OrderPaymentStatus.failed,
    'cancelled' => OrderPaymentStatus.cancelled,
    'refunded' => OrderPaymentStatus.refunded,
    _ => null,
  };
}

/// The latest payment attempt's status from the nested
/// `payments` rows. Online retries add attempt rows; the
/// newest by `created_at` is the one the customer sees (a
/// paid row always wins over an older failed attempt, and a
/// newer failed retry never hides an earlier paid one —
/// the webhook settles exactly one attempt).
OrderPaymentStatus? latestPaymentStatus(Object? paymentsValue) {
  final rows = _asRows(paymentsValue);
  if (rows.isEmpty) return null;
  final sorted = [...rows]
    ..sort((a, b) {
      final aAt = _asDateTimeOrNull(a['created_at']);
      final bAt = _asDateTimeOrNull(b['created_at']);
      if (aAt == null || bAt == null) return 0;
      return bAt.compareTo(aAt);
    });
  final newest = _paymentStatusFromDbValue(sorted.first['status'] as String?);
  // A stray later attempt row must not hide a settled
  // payment, but a refund recorded after it is the truth.
  if (newest != OrderPaymentStatus.refunded &&
      sorted.any((row) => row['status'] == 'paid')) {
    return OrderPaymentStatus.paid;
  }
  return newest;
}

/// One `orders` row with nested items/payments, as the list
/// reads it. [imageUrlFor] resolves a snapshotted storage
/// path to its public URL.
OrderSummary orderSummaryFromRow(
  Map<String, dynamic> row, {
  required String Function(String storagePath) imageUrlFor,
}) {
  final items = _asRows(row['order_items']);
  final thumbnails = <String>[];
  var itemCount = 0;
  for (final item in items) {
    itemCount += _asInt(item['quantity']);
    final path = _asStringOrNull(item['product_image_path']);
    if (path != null && thumbnails.length < 3) {
      thumbnails.add(imageUrlFor(path));
    }
  }
  return OrderSummary(
    id: row['id'] as String? ?? '',
    status:
        OrderStatus.fromDbValue(row['status'] as String?) ??
        OrderStatus.pending,
    paymentMethod:
        CheckoutPaymentMethod.fromDbValue(row['payment_method'] as String?) ??
        CheckoutPaymentMethod.cashOnDelivery,
    paymentStatus: latestPaymentStatus(row['payments']),
    total: _asDouble(row['total']),
    placedAt: _asDateTime(row['placed_at'] ?? row['created_at']),
    itemCount: itemCount,
    thumbnailUrls: thumbnails,
  );
}

/// One `order_items` snapshot row.
OrderItemSnapshot orderItemFromRow(
  Map<String, dynamic> row, {
  required String Function(String storagePath) imageUrlFor,
}) {
  final path = _asStringOrNull(row['product_image_path']);
  return OrderItemSnapshot(
    nameAr: row['product_name_ar'] as String? ?? '',
    nameEn: row['product_name_en'] as String? ?? '',
    variantLabelAr: _asStringOrNull(row['variant_label_ar']),
    variantLabelEn: _asStringOrNull(row['variant_label_en']),
    unitPrice: _asDouble(row['unit_price']),
    quantity: _asInt(row['quantity']),
    lineTotal: _asDouble(row['line_total']),
    imageUrl: path == null ? null : imageUrlFor(path),
  );
}

/// The `shipping_address` jsonb snapshot `place_order` wrote.
OrderAddressSnapshot orderAddressFromSnapshot(Object? value) {
  final snapshot = value is Map
      ? Map<String, dynamic>.from(value)
      : const <String, dynamic>{};
  return OrderAddressSnapshot(
    recipientName: snapshot['recipient_name'] as String? ?? '',
    phone: snapshot['phone'] as String? ?? '',
    governorateNameAr: _asStringOrNull(snapshot['governorate_name_ar']),
    governorateNameEn: _asStringOrNull(snapshot['governorate_name_en']),
    city: snapshot['city'] as String? ?? '',
    street: snapshot['street'] as String? ?? '',
    building: _asStringOrNull(snapshot['building']),
    floor: _asStringOrNull(snapshot['floor']),
    apartment: _asStringOrNull(snapshot['apartment']),
    notes: _asStringOrNull(snapshot['notes']),
    latitude: _asDoubleOrNull(snapshot['latitude']),
    longitude: _asDoubleOrNull(snapshot['longitude']),
  );
}

/// One `delivery_tracking` row (nested object or list,
/// depending on how PostgREST embeds the one-to-one).
DeliveryTracking? deliveryTrackingFromRow(Object? value) {
  final rows = _asRows(value);
  if (rows.isEmpty) return null;
  final row = rows.first;
  return DeliveryTracking(
    status:
        DeliveryStatus.fromDbValue(row['status'] as String?) ??
        DeliveryStatus.pending,
    courierName: _asStringOrNull(row['courier_name']),
    courierPhone: _asStringOrNull(row['courier_phone']),
    latitude: _asDoubleOrNull(row['latitude']),
    longitude: _asDoubleOrNull(row['longitude']),
    estimatedDeliveryAt: _asDateTimeOrNull(row['estimated_delivery_at']),
  );
}

/// One `orders` row with nested items, payments and tracking,
/// as the details screen reads it.
OrderDetails orderDetailsFromRow(
  Map<String, dynamic> row, {
  required String Function(String storagePath) imageUrlFor,
}) {
  return OrderDetails(
    id: row['id'] as String? ?? '',
    status:
        OrderStatus.fromDbValue(row['status'] as String?) ??
        OrderStatus.pending,
    paymentMethod:
        CheckoutPaymentMethod.fromDbValue(row['payment_method'] as String?) ??
        CheckoutPaymentMethod.cashOnDelivery,
    paymentStatus: latestPaymentStatus(row['payments']),
    subtotal: _asDouble(row['subtotal']),
    discountAmount: _asDouble(row['discount_amount']),
    shippingFee: _asDouble(row['shipping_fee']),
    total: _asDouble(row['total']),
    promoCode: _asStringOrNull(row['promo_code']),
    placedAt: _asDateTime(row['placed_at'] ?? row['created_at']),
    address: orderAddressFromSnapshot(row['shipping_address']),
    notes: _asStringOrNull(row['notes']),
    items: [
      for (final item in _asRows(row['order_items']))
        orderItemFromRow(item, imageUrlFor: imageUrlFor),
    ],
    tracking: deliveryTrackingFromRow(row['delivery_tracking']),
  );
}

/// The `simulate_courier_step` answer: the order's new
/// status. Anything unrecognized reads as pending rather
/// than crashing the simulation loop; the details re-read
/// that follows shows the truth.
OrderStatus simulationStatusFromJson(Object? value) {
  if (value is Map) {
    return OrderStatus.fromDbValue(value['order_status'] as String?) ??
        OrderStatus.pending;
  }
  return OrderStatus.pending;
}
