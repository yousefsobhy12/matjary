import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matjary/features/orders/domain/repositories/orders_repository.dart';
import 'package:matjary/features/orders/presentation/cubit/orders_state.dart';

/// Drives "My orders": the first load, pull-to-refresh, and
/// live updates. A Realtime signal on the customer's orders
/// triggers a silent re-read, so a status change (webhook
/// confirmation, courier step, cancellation) appears without
/// the customer refreshing. If the subscription drops, it
/// resubscribes after a pause and re-reads once, so the list
/// never silently goes stale.
///
/// One cubit per visit (a factory in DI): leaving the screen
/// closes it and cancels the subscription.
class OrdersCubit extends Cubit<OrdersState> {
  new(this._repository, {this.resubscribeDelay = const Duration(seconds: 5)})
    : super(const OrdersState());

  final OrdersRepository _repository;

  /// Pause before resubscribing after a dropped realtime
  /// subscription. Injectable so tests do not wait.
  final Duration resubscribeDelay;

  StreamSubscription<void>? _subscription;
  Timer? _resubscribeTimer;
  bool _fetchInFlight = false;
  bool _refreshQueued = false;
  int _generation = 0;

  /// First load (or retry after an error). Starts the live
  /// subscription alongside it.
  Future<void> load() async {
    _startWatching();
    if (state.orders.isEmpty) {
      emit(state.copyWith(status: OrdersStatus.loading, clearFailure: true));
    }
    await _fetch();
  }

  /// Pull-to-refresh: re-reads over the visible list.
  Future<void> refresh() => _fetch(silent: state.orders.isNotEmpty);

  Future<void> _fetch({bool silent = false}) async {
    if (_fetchInFlight) {
      // Coalesce bursts (a simulation step fires several
      // change events): one more re-read after this one.
      _refreshQueued = true;
      return;
    }
    _fetchInFlight = true;
    final generation = ++_generation;
    if (silent) emit(state.copyWith(refreshing: true));
    final result = await _repository.fetchOrders();
    _fetchInFlight = false;
    if (isClosed || generation != _generation) return;
    result.fold(
      (failure) {
        // A silent refresh failing keeps the visible list;
        // only a load with nothing to show becomes the error
        // state.
        if (state.orders.isEmpty) {
          emit(
            state.copyWith(
              status: OrdersStatus.error,
              failure: failure,
              refreshing: false,
            ),
          );
        } else {
          emit(state.copyWith(refreshing: false));
        }
      },
      (orders) {
        emit(
          state.copyWith(
            status: OrdersStatus.ready,
            orders: orders,
            refreshing: false,
            clearFailure: true,
          ),
        );
      },
    );
    if (_refreshQueued && !isClosed) {
      _refreshQueued = false;
      await _fetch(silent: true);
    }
  }

  void _startWatching() {
    if (_subscription != null) return;
    _subscription = _repository.watchOrders().listen(
      (_) => unawaited(_fetch(silent: state.orders.isNotEmpty)),
      onError: (Object _) {
        // The subscription dropped. Re-read once (the change
        // that killed it may have been a real one), then
        // resubscribe after a pause.
        _subscription = null;
        unawaited(_fetch(silent: state.orders.isNotEmpty));
        _resubscribeTimer?.cancel();
        _resubscribeTimer = Timer(resubscribeDelay, () {
          if (!isClosed) _startWatching();
        });
      },
    );
  }

  @override
  Future<void> close() async {
    _resubscribeTimer?.cancel();
    await _subscription?.cancel();
    _subscription = null;
    await super.close();
  }
}
