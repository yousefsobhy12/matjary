import 'package:matjary/features/orders/domain/entities/order.dart';

/// The backend calls behind the orders repository. The
/// repository owns failure mapping; this layer only talks to
/// Supabase and throws its own typed exceptions for the cases
/// the UI explains differently (no session, and the stable
/// `matjary:<code>` errors the order RPCs raise).
abstract class OrdersRemoteDataSource {
  /// The signed-in customer's orders, newest first.
  Future<List<OrderSummary>> fetchOrders();

  /// One order in full, or null when it does not exist or
  /// belongs to someone else (RLS hides both the same way).
  Future<OrderDetails?> fetchOrderDetails(String orderId);

  /// Realtime change signals for the customer's orders.
  /// Errors mean the subscription dropped.
  Stream<void> watchOrders();

  /// Realtime change signals for one order and its courier
  /// tracking row. Errors mean the subscription dropped.
  Stream<void> watchOrder(String orderId);

  /// The `cancel_order` RPC for a still-pending order.
  Future<void> cancelOrder(String orderId);

  /// The demo `simulate_courier_step` RPC; returns the
  /// order's new status.
  Future<OrderStatus> simulateCourierStep(String orderId);
}

/// Thrown when an orders call is attempted without a
/// signed-in user. The repository maps it to a
/// session-expired failure; the UI never shows this type.
class OrdersNotSignedInException implements Exception {
  const new();
}

/// A stable error code from an order RPC, raised as
/// `matjary:<code>` in SQL (see the S4/S13 migrations). The
/// repository maps each code to a typed failure.
class OrderRpcException implements Exception {
  const new(this.code);

  /// The code after the `matjary:` prefix, e.g.
  /// `order_not_cancellable`.
  final String code;
}
