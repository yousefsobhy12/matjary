import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/checkout/domain/entities/checkout.dart';
import 'package:matjary/features/orders/domain/entities/order.dart';
import 'package:matjary/features/orders/domain/repositories/orders_repository.dart';

/// In-memory orders, so cubit and widget tests drive the
/// real screens without a live backend. Realtime signals are
/// a broadcast controller the test ticks by hand; the demo
/// simulation walks a scripted status sequence and mirrors
/// it into the stored details, like the RPC would.
class FakeOrdersRepository implements OrdersRepository {
  new({
    this.configured = true,
    List<OrderSummary>? orders,
    Map<String, OrderDetails>? detailsById,
    this.failure,
    this.cancelFailure,
    this.simulationFailure,
    List<OrderStatus>? simulationSteps,
  }) : orders = orders ?? [sampleSummary, sampleDeliveredSummary],
       detailsById =
           detailsById ??
           {
             sampleDetails.id: sampleDetails,
             sampleDeliveredDetails.id: sampleDeliveredDetails,
           },
       simulationSteps = simulationSteps ?? [];

  final bool configured;
  List<OrderSummary> orders;
  final Map<String, OrderDetails> detailsById;

  /// When set, reads fail with this failure.
  Failure? failure;

  /// When set, cancelling fails with this failure.
  Failure? cancelFailure;

  /// When set, simulation steps fail with this failure.
  Failure? simulationFailure;

  /// Statuses successive simulation steps return; the last
  /// one repeats once the list runs out.
  final List<OrderStatus> simulationSteps;

  /// Tick to simulate a realtime change; add an error to
  /// simulate a dropped subscription.
  final StreamController<void> changes = StreamController<void>.broadcast();

  int fetchOrdersCalls = 0;
  int fetchDetailsCalls = 0;
  int cancelCalls = 0;
  int simulationCalls = 0;
  int watchCalls = 0;
  String? lastCancelledOrderId;

  static final sampleSummary = OrderSummary(
    id: 'order-1',
    status: OrderStatus.pending,
    paymentMethod: CheckoutPaymentMethod.cashOnDelivery,
    paymentStatus: OrderPaymentStatus.pending,
    total: 950,
    placedAt: DateTime(2026, 12, 14, 10, 30),
    itemCount: 2,
  );

  static final sampleDeliveredSummary = OrderSummary(
    id: 'order-2',
    status: OrderStatus.delivered,
    paymentMethod: CheckoutPaymentMethod.card,
    paymentStatus: OrderPaymentStatus.paid,
    total: 1500,
    placedAt: DateTime(2026, 12, 10, 9),
    itemCount: 1,
  );

  static final sampleDetails = OrderDetails(
    id: 'order-1',
    status: OrderStatus.pending,
    paymentMethod: CheckoutPaymentMethod.cashOnDelivery,
    paymentStatus: OrderPaymentStatus.pending,
    subtotal: 1000,
    discountAmount: 100,
    shippingFee: 50,
    total: 950,
    promoCode: 'WELCOME10',
    placedAt: DateTime(2026, 12, 14, 10, 30),
    address: const OrderAddressSnapshot(
      recipientName: 'Test Customer',
      phone: '01012345678',
      governorateNameAr: 'القاهرة',
      governorateNameEn: 'Cairo',
      city: 'Nasr City',
      street: 'Abbas El Akkad',
      building: '12',
      apartment: '5',
      latitude: 30.06,
      longitude: 31.25,
    ),
    items: const [
      OrderItemSnapshot(
        nameAr: 'حذاء رياضي',
        nameEn: 'Running shoes',
        variantLabelAr: '42 / أسود',
        variantLabelEn: '42 / Black',
        unitPrice: 500,
        quantity: 2,
        lineTotal: 1000,
      ),
    ],
    tracking: const DeliveryTracking(status: DeliveryStatus.pending),
  );

  static final sampleDeliveredDetails = OrderDetails(
    id: 'order-2',
    status: OrderStatus.delivered,
    paymentMethod: CheckoutPaymentMethod.card,
    paymentStatus: OrderPaymentStatus.paid,
    subtotal: 1450,
    discountAmount: 0,
    shippingFee: 50,
    total: 1500,
    placedAt: DateTime(2026, 12, 10, 9),
    address: const OrderAddressSnapshot(
      recipientName: 'Test Customer',
      phone: '01012345678',
      governorateNameAr: 'القاهرة',
      governorateNameEn: 'Cairo',
      city: 'Nasr City',
      street: 'Abbas El Akkad',
      latitude: 30.06,
      longitude: 31.25,
    ),
    items: const [
      OrderItemSnapshot(
        nameAr: 'سماعات',
        nameEn: 'Headphones',
        unitPrice: 1450,
        quantity: 1,
        lineTotal: 1450,
      ),
    ],
    tracking: DeliveryTracking(
      status: DeliveryStatus.delivered,
      courierName: 'أحمد سامي',
      courierPhone: '01000000000',
      latitude: 30.06,
      longitude: 31.25,
      estimatedDeliveryAt: DateTime(2026, 12, 10, 12),
    ),
  );

  @override
  bool get isConfigured => configured;

  Either<Failure, T> _result<T>(T value) {
    if (!configured) return const Left(ConfigurationFailure());
    final failure = this.failure;
    if (failure != null) return Left(failure);
    return Right(value);
  }

  @override
  Future<Either<Failure, List<OrderSummary>>> fetchOrders() async {
    fetchOrdersCalls++;
    return _result(List.of(orders));
  }

  @override
  Future<Either<Failure, OrderDetails>> fetchOrderDetails(
    String orderId,
  ) async {
    fetchDetailsCalls++;
    if (!configured) return const Left(ConfigurationFailure());
    final failure = this.failure;
    if (failure != null) return Left(failure);
    final details = detailsById[orderId];
    if (details == null) return const Left(NotFoundFailure());
    return Right(details);
  }

  @override
  Stream<void> watchOrders() {
    watchCalls++;
    if (!configured) {
      return Stream<void>.error(const ConfigurationFailure());
    }
    return changes.stream;
  }

  @override
  Stream<void> watchOrder(String orderId) {
    watchCalls++;
    if (!configured) {
      return Stream<void>.error(const ConfigurationFailure());
    }
    return changes.stream;
  }

  @override
  Future<Either<Failure, Unit>> cancelOrder(String orderId) async {
    cancelCalls++;
    lastCancelledOrderId = orderId;
    if (!configured) return const Left(ConfigurationFailure());
    final failure = cancelFailure;
    if (failure != null) return Left(failure);
    final details = detailsById[orderId];
    if (details != null) {
      detailsById[orderId] = _withStatus(details, OrderStatus.cancelled);
    }
    orders = [
      for (final order in orders)
        if (order.id == orderId)
          OrderSummary(
            id: order.id,
            status: OrderStatus.cancelled,
            paymentMethod: order.paymentMethod,
            paymentStatus: OrderPaymentStatus.cancelled,
            total: order.total,
            placedAt: order.placedAt,
            itemCount: order.itemCount,
            thumbnailUrls: order.thumbnailUrls,
          )
        else
          order,
    ];
    return const Right(unit);
  }

  @override
  Future<Either<Failure, OrderStatus>> simulateCourierStep(
    String orderId,
  ) async {
    simulationCalls++;
    if (!configured) return const Left(ConfigurationFailure());
    final failure = simulationFailure;
    if (failure != null) return Left(failure);
    final index = simulationCalls - 1;
    final status = simulationSteps.isEmpty
        ? OrderStatus.confirmed
        : simulationSteps[index < simulationSteps.length
              ? index
              : simulationSteps.length - 1];
    final details = detailsById[orderId];
    if (details != null) {
      detailsById[orderId] = _withStatus(details, status);
    }
    return Right(status);
  }

  OrderDetails _withStatus(OrderDetails details, OrderStatus status) {
    return OrderDetails(
      id: details.id,
      status: status,
      paymentMethod: details.paymentMethod,
      paymentStatus: status == OrderStatus.cancelled
          ? OrderPaymentStatus.cancelled
          : details.paymentStatus,
      subtotal: details.subtotal,
      discountAmount: details.discountAmount,
      shippingFee: details.shippingFee,
      total: details.total,
      promoCode: details.promoCode,
      placedAt: details.placedAt,
      address: details.address,
      notes: details.notes,
      items: details.items,
      tracking: DeliveryTracking(
        status: switch (status) {
          OrderStatus.pending ||
          OrderStatus.confirmed => DeliveryStatus.pending,
          OrderStatus.preparing => DeliveryStatus.preparing,
          OrderStatus.shipped => DeliveryStatus.onTheWay,
          OrderStatus.delivered => DeliveryStatus.delivered,
          OrderStatus.cancelled => DeliveryStatus.cancelled,
        },
        courierName: status == OrderStatus.pending ? null : 'أحمد سامي',
        courierPhone: status == OrderStatus.pending ? null : '01000000000',
        latitude: switch (status) {
          OrderStatus.preparing || OrderStatus.shipped => 30.088,
          OrderStatus.delivered => 30.06,
          _ => null,
        },
        longitude: switch (status) {
          OrderStatus.preparing || OrderStatus.shipped => 31.226,
          OrderStatus.delivered => 31.25,
          _ => null,
        },
        estimatedDeliveryAt: details.tracking?.estimatedDeliveryAt,
      ),
    );
  }
}
