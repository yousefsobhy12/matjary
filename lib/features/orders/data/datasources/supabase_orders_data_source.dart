import 'dart:async';

import 'package:matjary/features/orders/data/datasources/orders_remote_data_source.dart';
import 'package:matjary/features/orders/data/models/order_models.dart';
import 'package:matjary/features/orders/domain/entities/order.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

/// [OrdersRemoteDataSource] on Supabase: owner-only reads of
/// `orders` with their items, payments and tracking nested,
/// Realtime change signals, and the two order RPCs.
///
/// Only the publishable key ever reaches this client; row
/// level security exposes each user to their own orders only,
/// and Realtime applies the same policies to change events.
/// The explicit `user_id`/`id` filters below are for the
/// query planner and the realtime filter, not the security
/// boundary — RLS is.
class SupabaseOrdersDataSource implements OrdersRemoteDataSource {
  new(this._client);

  final supabase.SupabaseClient _client;

  static const String _imageBucket = 'product-images';

  /// The list reads only what a row shows: status, money,
  /// item quantities/thumbnails and payment attempts.
  static const String _summaryColumns =
      'id, status, payment_method, total, placed_at, '
      'order_items(quantity, product_image_path), '
      'payments(status, created_at)';

  static const String _detailsColumns =
      'id, status, payment_method, subtotal, discount_amount, '
      'shipping_fee, total, promo_code, shipping_address, notes, '
      'placed_at, '
      'order_items(product_name_ar, product_name_en, '
      'variant_label_ar, variant_label_en, unit_price, quantity, '
      'line_total, product_image_path), '
      'payments(status, created_at), '
      'delivery_tracking(status, courier_name, courier_phone, '
      'latitude, longitude, estimated_delivery_at)';

  /// Channel names must be unique per subscription: the list
  /// and the details can watch at the same time, and a
  /// resubscribe must not collide with the channel it
  /// replaces.
  int _channelCounter = 0;

  String _imageUrlFor(String storagePath) =>
      _client.storage.from(_imageBucket).getPublicUrl(storagePath);

  String get _userId {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw const OrdersNotSignedInException();
    return userId;
  }

  @override
  Future<List<OrderSummary>> fetchOrders() async {
    final userId = _userId;
    final rows = await _client
        .from('orders')
        .select(_summaryColumns)
        .eq('user_id', userId)
        .order('placed_at', ascending: false)
        // A generous history window; paging older orders is a
        // polish-session concern, not a tracking one.
        .limit(100);
    return [
      for (final row in rows)
        orderSummaryFromRow(row, imageUrlFor: _imageUrlFor),
    ];
  }

  @override
  Future<OrderDetails?> fetchOrderDetails(String orderId) async {
    _userId;
    final row = await _client
        .from('orders')
        .select(_detailsColumns)
        .eq('id', orderId)
        .maybeSingle();
    return row == null
        ? null
        : orderDetailsFromRow(row, imageUrlFor: _imageUrlFor);
  }

  @override
  Stream<void> watchOrders() {
    final userId = _userId;
    return _watch(
      bindings: [_Binding(table: 'orders', column: 'user_id', value: userId)],
    );
  }

  @override
  Stream<void> watchOrder(String orderId) {
    _userId;
    return _watch(
      bindings: [
        _Binding(table: 'orders', column: 'id', value: orderId),
        _Binding(
          table: 'delivery_tracking',
          column: 'order_id',
          value: orderId,
        ),
      ],
    );
  }

  /// One realtime channel carrying [bindings], as a signal
  /// stream: every change event is a tick, and a dropped
  /// subscription (channel error, timeout, close) is a stream
  /// error so the cubit can resubscribe after a pause instead
  /// of silently going stale. Cancelling the stream removes
  /// the channel — no subscription outlives its screen.
  Stream<void> _watch({required List<_Binding> bindings}) {
    late final StreamController<void> controller;
    supabase.RealtimeChannel? channel;
    var cancelled = false;

    void fail(Object error) {
      if (!cancelled && !controller.isClosed) {
        controller.addError(error);
      }
    }

    controller = StreamController<void>(
      onListen: () {
        final name = 'matjary-orders-${_channelCounter++}';
        var built = _client.channel(name);
        for (final binding in bindings) {
          built = built.onPostgresChanges(
            event: supabase.PostgresChangeEvent.all,
            schema: 'public',
            table: binding.table,
            filter: supabase.PostgresChangeFilter(
              type: supabase.PostgresChangeFilterType.eq,
              column: binding.column,
              value: binding.value,
            ),
            callback: (_) {
              if (!cancelled && !controller.isClosed) {
                controller.add(null);
              }
            },
          );
        }
        channel = built;
        built.subscribe((status, error) {
          switch (status) {
            case supabase.RealtimeSubscribeStatus.subscribed:
              // A fresh subscription may have missed changes
              // while it was down; one tick re-reads the truth.
              if (!cancelled && !controller.isClosed) {
                controller.add(null);
              }
            case supabase.RealtimeSubscribeStatus.channelError:
              fail(error ?? StateError('realtime channel error'));
            case supabase.RealtimeSubscribeStatus.timedOut:
              fail(StateError('realtime subscription timed out'));
            case supabase.RealtimeSubscribeStatus.closed:
              fail(StateError('realtime channel closed'));
          }
        });
      },
      onCancel: () async {
        cancelled = true;
        final current = channel;
        channel = null;
        if (current != null) {
          await _client.removeChannel(current);
        }
      },
    );
    return controller.stream;
  }

  @override
  Future<void> cancelOrder(String orderId) async {
    _userId;
    try {
      await _client.rpc<void>('cancel_order', params: {'p_order_id': orderId});
    } on supabase.PostgrestException catch (error) {
      final code = _rpcCode(error);
      if (code != null) throw OrderRpcException(code);
      rethrow;
    }
  }

  @override
  Future<OrderStatus> simulateCourierStep(String orderId) async {
    _userId;
    try {
      final result = await _client.rpc<dynamic>(
        'simulate_courier_step',
        params: {'p_order_id': orderId},
      );
      return simulationStatusFromJson(result);
    } on supabase.PostgrestException catch (error) {
      final code = _rpcCode(error);
      if (code != null) throw OrderRpcException(code);
      rethrow;
    }
  }

  /// The stable code inside a `matjary:<code>` RPC error, from
  /// whichever field PostgREST carried it in.
  String? _rpcCode(supabase.PostgrestException error) {
    for (final text in [error.message, error.details, error.hint]) {
      if (text is! String) continue;
      final match = RegExp('matjary:([a-z_]+)').firstMatch(text);
      if (match != null) return match.group(1);
    }
    return null;
  }
}

/// One table/filter pair on a realtime channel.
class _Binding {
  const new({required this.table, required this.column, required this.value});

  final String table;
  final String column;
  final String value;
}
