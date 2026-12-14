import 'package:equatable/equatable.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/orders/domain/entities/order.dart';

/// The order details states. Live refreshes, cancelling and
/// the demo simulation are flags on the ready state, so the
/// order stays on screen while it moves.
enum OrderDetailsStatus { loading, ready, error }

class OrderDetailsState extends Equatable {
  const new({
    this.status = OrderDetailsStatus.loading,
    this.details,
    this.failure,
    this.refreshing = false,
    this.cancelling = false,
    this.simulating = false,
    this.simulationFailure,
  });

  final OrderDetailsStatus status;

  /// The order in full, on the ready status.
  final OrderDetails? details;

  /// The load failure, on the error status. A
  /// [NotFoundFailure] gets its own explanation in the UI.
  final Failure? failure;

  /// A silent re-read (realtime tick, poll, pull-to-refresh)
  /// is in flight over the visible order.
  final bool refreshing;

  /// A cancel request is in flight; the button stays inert.
  final bool cancelling;

  /// The demo courier simulation is stepping on its timer.
  final bool simulating;

  /// Why the simulation stopped, for a snackbar. Cleared on
  /// the next start.
  final Failure? simulationFailure;

  OrderDetailsState copyWith({
    OrderDetailsStatus? status,
    OrderDetails? details,
    Failure? failure,
    bool? refreshing,
    bool? cancelling,
    bool? simulating,
    Failure? simulationFailure,
    bool clearFailure = false,
    bool clearSimulationFailure = false,
  }) {
    return OrderDetailsState(
      status: status ?? this.status,
      details: details ?? this.details,
      failure: clearFailure ? null : failure ?? this.failure,
      refreshing: refreshing ?? this.refreshing,
      cancelling: cancelling ?? this.cancelling,
      simulating: simulating ?? this.simulating,
      simulationFailure: clearSimulationFailure
          ? null
          : simulationFailure ?? this.simulationFailure,
    );
  }

  @override
  List<Object?> get props => [
    status,
    details,
    failure,
    refreshing,
    cancelling,
    simulating,
    simulationFailure,
  ];
}
