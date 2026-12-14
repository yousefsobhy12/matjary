import 'package:matjary/features/checkout/domain/entities/checkout.dart';

/// Row parsing for the checkout tables. Kept apart from the
/// Supabase data source so the shapes are testable without a
/// live backend. Numeric columns arrive as `num` or as strings
/// (Postgres `numeric` through PostgREST), so every amount goes
/// through [_asDouble].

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

/// One `shipping_rates` row.
ShippingRate shippingRateFromRow(Map<String, dynamic> row) {
  return ShippingRate(
    governorateCode: row['governorate_code'] as String? ?? '',
    nameAr: row['name_ar'] as String? ?? '',
    nameEn: row['name_en'] as String? ?? '',
    fee: _asDouble(row['fee']),
    minDeliveryDays: _asInt(row['min_delivery_days']),
    maxDeliveryDays: _asInt(row['max_delivery_days']),
  );
}

/// One `addresses` row.
DeliveryAddress deliveryAddressFromRow(Map<String, dynamic> row) {
  return DeliveryAddress(
    id: _asStringOrNull(row['id']),
    label: _asStringOrNull(row['label']),
    isDefault: row['is_default'] == true,
    recipientName: row['recipient_name'] as String? ?? '',
    phone: row['phone'] as String? ?? '',
    governorateCode: row['governorate_code'] as String? ?? '',
    city: row['city'] as String? ?? '',
    street: row['street'] as String? ?? '',
    building: _asStringOrNull(row['building']),
    floor: _asStringOrNull(row['floor']),
    apartment: _asStringOrNull(row['apartment']),
    notes: _asStringOrNull(row['notes']),
    latitude: _asDoubleOrNull(row['latitude']),
    longitude: _asDoubleOrNull(row['longitude']),
  );
}

/// The writable `addresses` columns for [address]. `user_id`
/// and `is_default` are added by the data source, which owns
/// the session; empty optional fields are stored as null so
/// the order snapshot stays clean.
Map<String, dynamic> deliveryAddressToRow(DeliveryAddress address) {
  String? clean(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  return {
    'label': clean(address.label),
    'recipient_name': address.recipientName.trim(),
    'phone': address.phone.trim(),
    'governorate_code': address.governorateCode,
    'city': address.city.trim(),
    'street': address.street.trim(),
    'building': clean(address.building),
    'floor': clean(address.floor),
    'apartment': clean(address.apartment),
    'notes': clean(address.notes),
    'latitude': address.latitude,
    'longitude': address.longitude,
  };
}

/// The Edge Function's session answer: the Paymob public key
/// and the one-off client secret for the SDK. Anything else
/// in the payload is ignored — the secret key never leaves
/// the function, so it cannot appear here.
PaymentSession? paymentSessionFromJson(Map<String, dynamic> json) {
  final publicKey = _asStringOrNull(json['public_key']);
  final clientSecret = _asStringOrNull(json['client_secret']);
  if (publicKey == null || clientSecret == null) return null;
  return PaymentSession(publicKey: publicKey, clientSecret: clientSecret);
}

/// One `payments` row as the result screen reads it. An
/// unknown status or method reads as pending cash on
/// delivery rather than crashing the poll: the next read (or
/// the webhook landing) corrects it.
OrderPayment orderPaymentFromRow(Map<String, dynamic> row) {
  return OrderPayment(
    status: switch (row['status']) {
      'paid' => OrderPaymentStatus.paid,
      'failed' => OrderPaymentStatus.failed,
      'cancelled' => OrderPaymentStatus.cancelled,
      'refunded' => OrderPaymentStatus.refunded,
      _ => OrderPaymentStatus.pending,
    },
    method:
        CheckoutPaymentMethod.fromDbValue(row['method'] as String?) ??
        CheckoutPaymentMethod.cashOnDelivery,
    amount: _asDouble(row['amount']),
  );
}
