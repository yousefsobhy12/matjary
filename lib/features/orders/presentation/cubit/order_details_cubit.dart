import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/orders/domain/repositories/orders_repository.dart';
import 'package:matjary/features/orders/presentation/cubit/order_details_state.dart';

/// Drives one order's details and live tracking.
///
/// Freshness comes from three layers, in order: Supabase
/// Realtime signals on the order and its courier row (the
/// main path — status and courier position update without a
/// manual refresh), resubscription with a re-read when the
/// subscription drops, and a slow poll as the safety net for
/// anything realtime cannot see (payment attempts are not
/// published, and a missed event must not strand the screen).
/// Every signal is a silent re-read, so parsing stays in one
/// place and events can never arrive out of order.
///
/// The demo courier simulation steps on a timer from here:
/// starting it is an explicit customer tap, each step is one
/// `simulate_courier_step` RPC, and leaving the screen (or
/// delivery) stops it. One cubit per visit; closing cancels
/// every subscription and timer.
class OrderDetailsCubit extends Cubit<OrderDetailsState> {
  new(
    this._repository,
    this.orderId, {
    this.pollInterval = const Duration(seconds: 20),
    this.resubscribeDelay = const Duration(seconds: 5),
    this.simulationInterval = const Duration(seconds: 4),
  }) : super(const OrderDetailsState());

  final OrdersRepository _repository;
  final String orderId;

  /// Safety-net re-read cadence while the screen is open.
  /// Injectable so tests poll instantly.
  final Duration pollInterval;

  /// Pause before resubscribing after a dropped realtime
  /// subscription. Injectable so tests do not wait.
  final Duration resubscribeDelay;

  /// Cadence of demo courier steps. Injectable for tests.
  final Duration simulationInterval;

  StreamSubscription<void>? _subscription;
  Timer? _pollTimer;
  Timer? _resubscribeTimer;
  Timer? _simulationTimer;
  bool _fetchInFlight = false;
  bool _refreshQueued = false;
  bool _stepInFlight = false;
  int _generation = 0;

  /// First load (or retry after an error). Starts the live
  /// subscription and the safety-net poll alongside it.
  Future<void> load() async {
    _startWatching();
    _startPolling();
    if (state.details == null) {
      emit(
        state.copyWith(status: OrderDetailsStatus.loading, clearFailure: true),
      );
    }
    await _fetch();
  }

  /// Pull-to-refresh: re-reads over the visible order.
  Future<void> refresh() => _fetch(silent: state.details != null);

  Future<void> _fetch({bool silent = false}) async {
    if (_fetchInFlight) {
      _refreshQueued = true;
      return;
    }
    _fetchInFlight = true;
    final generation = ++_generation;
    if (silent && state.details != null) {
      emit(state.copyWith(refreshing: true));
    }
    final result = await _repository.fetchOrderDetails(orderId);
    _fetchInFlight = false;
    if (isClosed || generation != _generation) return;
    result.fold(
      (failure) {
        if (state.details == null) {
          emit(
            state.copyWith(
              status: OrderDetailsStatus.error,
              failure: failure,
              refreshing: false,
            ),
          );
        } else {
          emit(state.copyWith(refreshing: false));
        }
      },
      (details) {
        emit(
          state.copyWith(
            status: OrderDetailsStatus.ready,
            details: details,
            refreshing: false,
            clearFailure: true,
          ),
        );
        // The order finished (delivered or cancelled, here or
        // elsewhere): the simulation has nowhere to go.
        if (state.simulating && !details.canSimulateDelivery) {
          stopSimulation();
        }
      },
    );
    if (_refreshQueued && !isClosed) {
      _refreshQueued = false;
      await _fetch(silent: true);
    }
  }

  void _startWatching() {
    if (_subscription != null) return;
    _subscription = _repository
        .watchOrder(orderId)
        .listen(
          (_) => unawaited(_fetch(silent: true)),
          onError: (Object _) {
            _subscription = null;
            unawaited(_fetch(silent: true));
            _resubscribeTimer?.cancel();
            _resubscribeTimer = Timer(resubscribeDelay, () {
              if (!isClosed) _startWatching();
            });
          },
        );
  }

  void _startPolling() {
    _pollTimer ??= Timer.periodic(pollInterval, (_) {
      if (!isClosed && state.details != null) {
        unawaited(_fetch(silent: true));
      }
    });
  }

  /// Cancels the order through `cancel_order`. Returns the
  /// failure for a snackbar, or null on success; the screen
  /// then re-reads (the realtime tick would too, but the
  /// customer should not wait on it to see the result).
  Future<Failure?> cancelOrder() async {
    if (state.cancelling) return null;
    stopSimulation();
    emit(state.copyWith(cancelling: true));
    final result = await _repository.cancelOrder(orderId);
    if (isClosed) return null;
    emit(state.copyWith(cancelling: false));
    final failure = result.fold<Failure?>((failure) => failure, (_) => null);
    await _fetch(silent: true);
    return failure;
  }

  /// Starts the demo courier: one step now, then a step per
  /// [simulationInterval] until delivery, a failure, or the
  /// customer stops it. Each step writes through the RPC and
  /// the realtime tick (plus this re-read) moves the map.
  void startSimulation() {
    final details = state.details;
    if (state.simulating || details == null || !details.canSimulateDelivery) {
      return;
    }
    emit(state.copyWith(simulating: true, clearSimulationFailure: true));
    unawaited(_simulationStep());
    _simulationTimer = Timer.periodic(simulationInterval, (_) {
      unawaited(_simulationStep());
    });
  }

  void stopSimulation() {
    _simulationTimer?.cancel();
    _simulationTimer = null;
    if (state.simulating && !isClosed) {
      emit(state.copyWith(simulating: false));
    }
  }

  Future<void> _simulationStep() async {
    if (_stepInFlight || isClosed) return;
    _stepInFlight = true;
    final result = await _repository.simulateCourierStep(orderId);
    _stepInFlight = false;
    if (isClosed) return;
    await result.fold(
      (failure) async {
        stopSimulation();
        emit(state.copyWith(simulationFailure: failure));
        await _fetch(silent: true);
      },
      (status) async {
        if (status.isFinished) stopSimulation();
        await _fetch(silent: true);
      },
    );
  }

  @override
  Future<void> close() async {
    _pollTimer?.cancel();
    _resubscribeTimer?.cancel();
    _simulationTimer?.cancel();
    await _subscription?.cancel();
    _subscription = null;
    await super.close();
  }
}
