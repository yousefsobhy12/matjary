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

/// A delivery address as the checkout form collects it and the
/// `addresses` table stores it. `place_order` takes the saved
/// row's id and snapshots the address into the order, so the
/// checkout always saves the address first — a later edit of
/// the saved address can never rewrite a placed order.
///
/// A null [id] is a new address; a saved one carries its row id
/// so re-checking out updates the same default address instead
/// of piling up a new row per order. Managing several addresses
/// is the profile session (S14).
class DeliveryAddress extends Equatable {
  const new({
    required this.recipientName,
    required this.phone,
    required this.governorateCode,
    required this.city,
    required this.street,
    this.id,
    this.building,
    this.floor,
    this.apartment,
    this.notes,
    this.latitude,
    this.longitude,
  });

  final String? id;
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

  @override
  List<Object?> get props => [
    id,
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
