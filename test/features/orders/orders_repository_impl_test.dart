import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/checkout/domain/entities/checkout.dart';
import 'package:matjary/features/orders/data/datasources/orders_remote_data_source.dart';
import 'package:matjary/features/orders/data/repositories/orders_repository_impl.dart';
import 'package:matjary/features/orders/domain/entities/order.dart';

class _FakeOrdersDataSource implements OrdersRemoteDataSource {
  bool signedIn = true;
  String? rpcCode;
  OrderDetails? details;
  final StreamController<void> changes = StreamController<void>.broadcast();

  static final summary = OrderSummary(
    id: 'order-1',
    status: OrderStatus.pending,
    paymentMethod: CheckoutPaymentMethod.cashOnDelivery,
    total: 150,
    placedAt: DateTime(2026, 12, 14),
    itemCount: 1,
  );

  void _throwIfNeeded() {
    if (!signedIn) throw const OrdersNotSignedInException();
    final code = rpcCode;
    if (code != null) throw OrderRpcException(code);
  }

  @override
  Future<List<OrderSummary>> fetchOrders() async {
    _throwIfNeeded();
    return [summary];
  }

  @override
  Future<OrderDetails?> fetchOrderDetails(String orderId) async {
    _throwIfNeeded();
    return details;
  }

  @override
  Stream<void> watchOrders() {
    if (!signedIn) throw const OrdersNotSignedInException();
    return changes.stream;
  }

  @override
  Stream<void> watchOrder(String orderId) {
    if (!signedIn) throw const OrdersNotSignedInException();
    return changes.stream;
  }

  @override
  Future<void> cancelOrder(String orderId) async {
    _throwIfNeeded();
  }

  @override
  Future<OrderStatus> simulateCourierStep(String orderId) async {
    _throwIfNeeded();
    return OrderStatus.confirmed;
  }
}

void main() {
  group('OrdersRepositoryImpl', () {
    test('without defines every call is a configuration failure', () async {
      final repository = OrdersRepositoryImpl(null);

      expect(repository.isConfigured, isFalse);
      expect(
        await repository.fetchOrders(),
        const Left<Failure, List<OrderSummary>>(ConfigurationFailure()),
      );
      expect(
        await repository.cancelOrder('order-1'),
        const Left<Failure, Unit>(ConfigurationFailure()),
      );
      await expectLater(
        repository.watchOrders(),
        emitsError(isA<ConfigurationFailure>()),
      );
    });

    test('a missing session is a session-expired failure', () async {
      final dataSource = _FakeOrdersDataSource()..signedIn = false;
      final repository = OrdersRepositoryImpl(dataSource);

      expect(
        await repository.fetchOrders(),
        const Left<Failure, List<OrderSummary>>(SessionExpiredFailure()),
      );
      await expectLater(
        repository.watchOrder('order-1'),
        emitsError(isA<SessionExpiredFailure>()),
      );
    });

    test('a hidden order reads as not found', () async {
      final repository = OrdersRepositoryImpl(_FakeOrdersDataSource());

      expect(
        await repository.fetchOrderDetails('someone-elses'),
        const Left<Failure, OrderDetails>(NotFoundFailure()),
      );
    });

    test('RPC codes map to their typed failures', () async {
      final cases = <String, Failure>{
        'not_authenticated': const SessionExpiredFailure(),
        'order_not_found': const NotFoundFailure(),
        'order_not_cancellable': const OrderNotCancellableFailure(),
        'simulation_not_available': const SimulationUnavailableFailure(),
        'something_new': const ServerFailure(),
      };

      for (final entry in cases.entries) {
        final dataSource = _FakeOrdersDataSource()..rpcCode = entry.key;
        final repository = OrdersRepositoryImpl(dataSource);

        expect(
          await repository.cancelOrder('order-1'),
          Left<Failure, Unit>(entry.value),
          reason: entry.key,
        );
        expect(
          await repository.simulateCourierStep('order-1'),
          Left<Failure, OrderStatus>(entry.value),
          reason: entry.key,
        );
      }
    });

    test('successful calls pass through', () async {
      final repository = OrdersRepositoryImpl(_FakeOrdersDataSource());

      final orders = await repository.fetchOrders();
      expect(orders.isRight(), isTrue);
      expect(
        await repository.simulateCourierStep('order-1'),
        const Right<Failure, OrderStatus>(OrderStatus.confirmed),
      );
      expect(
        await repository.cancelOrder('order-1'),
        const Right<Failure, Unit>(unit),
      );
    });

    test('watch streams pass change signals through', () async {
      final dataSource = _FakeOrdersDataSource();
      final repository = OrdersRepositoryImpl(dataSource);

      final expectation = expectLater(
        repository.watchOrder('order-1'),
        emitsInOrder([null, null]),
      );
      dataSource.changes
        ..add(null)
        ..add(null);
      await expectation;
      await dataSource.changes.close();
    });
  });
}
