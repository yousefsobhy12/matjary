import 'package:fpdart/fpdart.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/orders/domain/entities/order.dart';

/// The customer's orders: history, one order's details, live
/// change signals, cancelling, and the demo courier feed.
///
/// Reads are owner-only through row level security. Writes
/// exist only as RPCs (`cancel_order`, and the demo
/// `simulate_courier_step`); the app has no direct write
/// access to orders or tracking, so a status can never be
/// forged from the client.
abstract class OrdersRepository {
  /// Whether the Supabase defines were provided at run time.
  bool get isConfigured;

  /// The signed-in customer's orders, newest first.
  Future<Either<Failure, List<OrderSummary>>> fetchOrders();

  /// One order in full. Another customer's order (or a
  /// missing one) fails with [NotFoundFailure] — RLS makes
  /// the two indistinguishable, on purpose.
  Future<Either<Failure, OrderDetails>> fetchOrderDetails(String orderId);

  /// Fires whenever any of the customer's orders changes
  /// (Supabase Realtime on `orders`, filtered to the owner),
  /// so the list refreshes itself. The signal carries no
  /// payload: the cubit re-reads, which keeps one parsing
  /// path and makes missed or reordered events harmless.
  /// Errors mean the subscription dropped and the caller
  /// should resubscribe after a pause.
  Stream<void> watchOrders();

  /// Fires whenever this order or its courier tracking row
  /// changes (Realtime on `orders` and `delivery_tracking`),
  /// so status and courier position update without a manual
  /// refresh. Same signal-and-reread contract as
  /// [watchOrders].
  Stream<void> watchOrder(String orderId);

  /// Cancels a still-pending order through `cancel_order`:
  /// stock and promo use are restored server-side in the same
  /// transaction. A paid or already-moving order fails with
  /// [OrderNotCancellableFailure].
  Future<Either<Failure, Unit>> cancelOrder(String orderId);

  /// Advances the demo courier one step through
  /// `simulate_courier_step` and returns the order's new
  /// status. Demo only: it stands in for the store and the
  /// courier until those exist (see
  /// `docs/order-tracking.md`). The RPC enforces ownership
  /// and refuses finished or unpaid online orders with
  /// [SimulationUnavailableFailure].
  Future<Either<Failure, OrderStatus>> simulateCourierStep(String orderId);
}
