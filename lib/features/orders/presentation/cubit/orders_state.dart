import 'package:equatable/equatable.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/orders/domain/entities/order.dart';

/// The orders list states. Refreshing (pull-to-refresh or a
/// realtime tick) is a flag on the ready state, not its own
/// status, so the list stays on screen while it updates.
enum OrdersStatus { loading, ready, error }

class OrdersState extends Equatable {
  const new({
    this.status = OrdersStatus.loading,
    this.orders = const [],
    this.failure,
    this.refreshing = false,
  });

  final OrdersStatus status;

  /// The customer's orders, newest first.
  final List<OrderSummary> orders;

  /// The load failure, on the error status.
  final Failure? failure;

  /// A silent re-read is in flight over the visible list.
  final bool refreshing;

  OrdersState copyWith({
    OrdersStatus? status,
    List<OrderSummary>? orders,
    Failure? failure,
    bool? refreshing,
    bool clearFailure = false,
  }) {
    return OrdersState(
      status: status ?? this.status,
      orders: orders ?? this.orders,
      failure: clearFailure ? null : failure ?? this.failure,
      refreshing: refreshing ?? this.refreshing,
    );
  }

  @override
  List<Object?> get props => [status, orders, failure, refreshing];
}
