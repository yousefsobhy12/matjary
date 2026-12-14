import 'package:equatable/equatable.dart';

/// The shipping price and delivery window for one governorate,
/// from the `shipping_rates` table seeded in S4. The fee shown
/// at checkout is for display: `place_order` reads the same row
/// server-side, so the charged fee never comes from the app.
class ShippingRate extends Equatable {
  const new({
    required this.governorateCode,
    required this.nameAr,
    required this.nameEn,
    required this.fee,
    required this.minDeliveryDays,
    required this.maxDeliveryDays,
  });

  /// The stable code the address row references (`cairo`, …).
  final String governorateCode;
  final String nameAr;
  final String nameEn;

  /// The delivery fee in EGP.
  final double fee;
  final int minDeliveryDays;
  final int maxDeliveryDays;

  String nameFor({required bool isArabic}) => isArabic ? nameAr : nameEn;

  @override
  List<Object?> get props => [
    governorateCode,
    nameAr,
    nameEn,
    fee,
    minDeliveryDays,
    maxDeliveryDays,
  ];
}

/// A delivery address as the address form collects it and the
/// `addresses` table stores it. `place_order` takes the saved
/// row's id and snapshots the address into the order, so the
/// checkout always saves the address first — a later edit of
/// the saved address can never rewrite a placed order.
///
/// A null [id] is a new address; a saved one carries its row id
/// so editing it updates the same row. An account keeps several
/// addresses (managed from the profile, picked at checkout);
/// exactly one is the [isDefault] the checkout pre-selects,
/// enforced by a partial unique index in the database.
class DeliveryAddress extends Equatable {
  const new({
    required this.recipientName,
    required this.phone,
    required this.governorateCode,
    required this.city,
    required this.street,
    this.id,
    this.label,
    this.isDefault = false,
    this.building,
    this.floor,
    this.apartment,
    this.notes,
    this.latitude,
    this.longitude,
  });

  final String? id;

  /// The customer's own name for the place ("Home", "Work"),
  /// shown in the address book and the checkout picker.
  final String? label;

  /// The address checkout pre-selects. At most one per account.
  final bool isDefault;
  final String recipientName;
  final String phone;
  final String governorateCode;
  final String city;
  final String street;
  final String? building;
  final String? floor;
  final String? apartment;

  /// Delivery notes for the courier, snapshotted with the order.
  final String? notes;

  /// The map pin. Optional in the schema, but the checkout asks
  /// the customer to drop one so the courier can find the door.
  final double? latitude;
  final double? longitude;

  bool get hasPin => latitude != null && longitude != null;

  DeliveryAddress copyWith({
    String? recipientName,
    String? phone,
    bool? isDefault,
    double? latitude,
    double? longitude,
  }) {
    return DeliveryAddress(
      id: id,
      label: label,
      isDefault: isDefault ?? this.isDefault,
      recipientName: recipientName ?? this.recipientName,
      phone: phone ?? this.phone,
      governorateCode: governorateCode,
      city: city,
      street: street,
      building: building,
      floor: floor,
      apartment: apartment,
      notes: notes,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }

  @override
  List<Object?> get props => [
    id,
    label,
    isDefault,
    recipientName,
    phone,
    governorateCode,
    city,
    street,
    building,
    floor,
    apartment,
    notes,
    latitude,
    longitude,
  ];
}

/// What the customer pays on delivery, for display: the cart
/// subtotal, the validated promo discount, the governorate
/// shipping fee and the payable total. Every amount is either
/// read from the backend or derived from amounts that were;
/// `place_order` recomputes all of it server-side.
class CheckoutTotals extends Equatable {
  const new({
    required this.subtotal,
    required this.discountAmount,
    required this.shippingFee,
    required this.total,
  });

  final double subtotal;
  final double discountAmount;
  final double shippingFee;
  final double total;

  @override
  List<Object?> get props => [subtotal, discountAmount, shippingFee, total];
}

/// A placed order: the id `place_order` returned. The success
/// screen shows a short form of it; the full order history and
/// tracking land with S13.
class PlacedOrder extends Equatable {
  const new({required this.id});

  final String id;

  /// The first block of the uuid, upper-cased — short enough to
  /// read over the phone, unique enough to quote to support.
  String get shortId {
    final compact = id.replaceAll('-', '');
    final head = compact.length > 8 ? compact.substring(0, 8) : compact;
    return head.toUpperCase();
  }

  @override
  List<Object?> get props => [id];
}

/// How the customer pays for an order. The values mirror the
/// `payment_method` enum in the database (S4): cash on
/// delivery, or Paymob by card or mobile wallet (test mode in
/// the MVP). Card and wallet are separate choices because the
/// order row records the method before Paymob is opened, and
/// each maps to its own Paymob integration.
enum CheckoutPaymentMethod {
  cashOnDelivery('cash_on_delivery'),
  card('card'),
  wallet('wallet');

  new(this.dbValue);

  /// The `payment_method` enum value `place_order` expects.
  final String dbValue;

  /// Whether paying happens online through Paymob, before
  /// delivery, instead of in cash at the door.
  bool get isPaymob => this != CheckoutPaymentMethod.cashOnDelivery;

  /// The method a database row carries, or null for a value
  /// this build does not know.
  static CheckoutPaymentMethod? fromDbValue(String? value) {
    for (final method in CheckoutPaymentMethod.values) {
      if (method.dbValue == value) return method;
    }
    return null;
  }
}

/// A Paymob payment session for one order, created by the
/// `paymob-create-intention` Edge Function. The function holds
/// the secret key and reads the amount from the order row; the
/// app only receives the public key and the one-off client
/// secret the Paymob SDK needs to open its payment screen.
class PaymentSession extends Equatable {
  const new({required this.publicKey, required this.clientSecret});

  final String publicKey;
  final String clientSecret;

  @override
  List<Object?> get props => [publicKey, clientSecret];
}

/// Where one online payment attempt stands, mirroring the
/// `payment_status` enum. Only the Paymob webhook moves an
/// attempt to [paid] or [failed]; the payment screen's own
/// result is never trusted as proof of payment.
enum OrderPaymentStatus { pending, paid, failed, cancelled, refunded }

/// The latest payment attempt recorded for an order, read back
/// from the `payments` table (own rows only, through RLS)
/// after the Paymob screen closes.
class OrderPayment extends Equatable {
  const new({required this.status, required this.method, required this.amount});

  final OrderPaymentStatus status;
  final CheckoutPaymentMethod method;

  /// The attempt amount in EGP, as recorded server-side.
  final double amount;

  @override
  List<Object?> get props => [status, method, amount];
}
