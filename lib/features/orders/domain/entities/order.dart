import 'package:equatable/equatable.dart';
import 'package:matjary/features/checkout/domain/entities/checkout.dart';

/// Where an order stands, mirroring the `order_status` enum
/// (S4). Only the backend moves an order between these: the
/// Paymob webhook confirms a paid order, `cancel_order`
/// cancels a pending one, and the demo courier simulation
/// (S13) plays the store and courier for the rest. The app
/// never writes a status itself.
enum OrderStatus {
  pending,
  confirmed,
  preparing,
  shipped,
  delivered,
  cancelled;

  /// The status a database row carries, or null for a value
  /// this build does not know.
  static OrderStatus? fromDbValue(String? value) {
    for (final status in OrderStatus.values) {
      if (status.name == value) return status;
    }
    return null;
  }

  /// Position on the delivery timeline, or -1 for a cancelled
  /// order (which gets its own banner instead of a timeline).
  int get timelineStep => switch (this) {
    OrderStatus.pending => 0,
    OrderStatus.confirmed => 1,
    OrderStatus.preparing => 2,
    OrderStatus.shipped => 3,
    OrderStatus.delivered => 4,
    OrderStatus.cancelled => -1,
  };

  bool get isFinished =>
      this == OrderStatus.delivered || this == OrderStatus.cancelled;
}

/// Where the courier stands, mirroring the `delivery_status`
/// enum (S4) on the `delivery_tracking` row.
enum DeliveryStatus {
  pending,
  preparing,
  onTheWay,
  delivered,
  cancelled;

  static DeliveryStatus? fromDbValue(String? value) {
    return switch (value) {
      'pending' => DeliveryStatus.pending,
      'preparing' => DeliveryStatus.preparing,
      'on_the_way' => DeliveryStatus.onTheWay,
      'delivered' => DeliveryStatus.delivered,
      'cancelled' => DeliveryStatus.cancelled,
      _ => null,
    };
  }
}

/// The short order number customers quote, shared by the list
/// and the details: the first block of the uuid, upper-cased.
String shortOrderId(String id) {
  final compact = id.replaceAll('-', '');
  final head = compact.length > 8 ? compact.substring(0, 8) : compact;
  return head.toUpperCase();
}

/// One row of "My orders": enough to recognize the order and
/// where it stands, without loading every line. The payment
/// status is the latest attempt's (online retries add rows;
/// the newest is the truth the customer cares about).
class OrderSummary extends Equatable {
  const new({
    required this.id,
    required this.status,
    required this.paymentMethod,
    required this.total,
    required this.placedAt,
    required this.itemCount,
    this.paymentStatus,
    this.thumbnailUrls = const [],
  });

  final String id;
  final OrderStatus status;

  /// How the customer pays, recorded on the order itself.
  final CheckoutPaymentMethod paymentMethod;

  /// The latest payment attempt's status, or null when no
  /// attempt row exists yet.
  final OrderPaymentStatus? paymentStatus;

  /// The payable total in EGP, computed server-side.
  final double total;

  final DateTime placedAt;

  /// Total units across the order's lines.
  final int itemCount;

  /// Up to three item thumbnails, from the image snapshots.
  final List<String> thumbnailUrls;

  String get shortId => shortOrderId(id);

  /// `cancel_order` only accepts a pending order (a paid one
  /// is already confirmed by the webhook), so that is exactly
  /// when the app offers cancelling.
  bool get isCancellable => status == OrderStatus.pending;

  @override
  List<Object?> get props => [
    id,
    status,
    paymentMethod,
    paymentStatus,
    total,
    placedAt,
    itemCount,
    thumbnailUrls,
  ];
}

/// One bought line, exactly as snapshotted at order time:
/// names, variant label, price and image survive later
/// catalog edits and deletions.
class OrderItemSnapshot extends Equatable {
  const new({
    required this.nameAr,
    required this.nameEn,
    required this.unitPrice,
    required this.quantity,
    required this.lineTotal,
    this.variantLabelAr,
    this.variantLabelEn,
    this.imageUrl,
  });

  final String nameAr;
  final String nameEn;
  final String? variantLabelAr;
  final String? variantLabelEn;

  /// The unit price in EGP as bought (variant delta included).
  final double unitPrice;
  final int quantity;
  final double lineTotal;

  /// Public URL of the snapshotted image, when one was stored.
  final String? imageUrl;

  String nameFor({required bool isArabic}) => isArabic ? nameAr : nameEn;

  String? variantLabelFor({required bool isArabic}) =>
      isArabic ? variantLabelAr : variantLabelEn;

  @override
  List<Object?> get props => [
    nameAr,
    nameEn,
    variantLabelAr,
    variantLabelEn,
    unitPrice,
    quantity,
    lineTotal,
    imageUrl,
  ];
}

/// The delivery address as snapshotted into the order. It is
/// deliberately not the saved address row: editing that later
/// must never rewrite where this order went.
class OrderAddressSnapshot extends Equatable {
  const new({
    required this.recipientName,
    required this.phone,
    required this.city,
    required this.street,
    this.governorateNameAr,
    this.governorateNameEn,
    this.building,
    this.floor,
    this.apartment,
    this.notes,
    this.latitude,
    this.longitude,
  });

  final String recipientName;
  final String phone;
  final String? governorateNameAr;
  final String? governorateNameEn;
  final String city;
  final String street;
  final String? building;
  final String? floor;
  final String? apartment;
  final String? notes;

  /// The delivery pin the customer dropped at checkout.
  final double? latitude;
  final double? longitude;

  bool get hasPin => latitude != null && longitude != null;

  String? governorateNameFor({required bool isArabic}) =>
      isArabic ? governorateNameAr : governorateNameEn;

  @override
  List<Object?> get props => [
    recipientName,
    phone,
    governorateNameAr,
    governorateNameEn,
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

/// The courier's side of the order, from `delivery_tracking`.
/// In the demo the simulated courier feed writes this row
/// (see `docs/order-tracking.md`); a real courier app would
/// write the same shape.
class DeliveryTracking extends Equatable {
  const new({
    required this.status,
    this.courierName,
    this.courierPhone,
    this.latitude,
    this.longitude,
    this.estimatedDeliveryAt,
  });

  final DeliveryStatus status;
  final String? courierName;
  final String? courierPhone;
  final double? latitude;
  final double? longitude;
  final DateTime? estimatedDeliveryAt;

  bool get hasCourierPosition => latitude != null && longitude != null;

  @override
  List<Object?> get props => [
    status,
    courierName,
    courierPhone,
    latitude,
    longitude,
    estimatedDeliveryAt,
  ];
}

/// Everything the order details screen shows: the summary
/// fields, the money breakdown, the item and address
/// snapshots, the latest payment attempt and the courier
/// tracking row.
class OrderDetails extends Equatable {
  const new({
    required this.id,
    required this.status,
    required this.paymentMethod,
    required this.subtotal,
    required this.discountAmount,
    required this.shippingFee,
    required this.total,
    required this.placedAt,
    required this.address,
    required this.items,
    this.paymentStatus,
    this.promoCode,
    this.notes,
    this.tracking,
  });

  final String id;
  final OrderStatus status;
  final CheckoutPaymentMethod paymentMethod;
  final OrderPaymentStatus? paymentStatus;

  /// Money in EGP, all computed server-side by `place_order`.
  final double subtotal;
  final double discountAmount;
  final double shippingFee;
  final double total;

  /// The promo code as redeemed, kept even if it is deleted.
  final String? promoCode;

  final DateTime placedAt;
  final OrderAddressSnapshot address;

  /// Order notes the customer wrote at checkout, if any.
  final String? notes;

  final List<OrderItemSnapshot> items;
  final DeliveryTracking? tracking;

  String get shortId => shortOrderId(id);

  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);

  bool get isCancellable => status == OrderStatus.pending;

  /// Whether the demo courier simulation may advance this
  /// order. Mirrors the `simulate_courier_step` guard rails:
  /// finished orders never move, and an unpaid online order
  /// waits for the Paymob webhook to confirm it (cash on
  /// delivery is accepted by the store, which the simulation
  /// plays). The RPC re-checks all of this server-side.
  bool get canSimulateDelivery {
    if (status.isFinished) return false;
    if (status != OrderStatus.pending) return true;
    return paymentMethod == CheckoutPaymentMethod.cashOnDelivery ||
        paymentStatus == OrderPaymentStatus.paid;
  }

  @override
  List<Object?> get props => [
    id,
    status,
    paymentMethod,
    paymentStatus,
    subtotal,
    discountAmount,
    shippingFee,
    total,
    promoCode,
    placedAt,
    address,
    notes,
    items,
    tracking,
  ];
}
