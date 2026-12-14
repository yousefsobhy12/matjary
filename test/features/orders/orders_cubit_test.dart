import 'package:flutter_test/flutter_test.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/orders/domain/entities/order.dart';
import 'package:matjary/features/orders/presentation/cubit/order_details_cubit.dart';
import 'package:matjary/features/orders/presentation/cubit/order_details_state.dart';
import 'package:matjary/features/orders/presentation/cubit/orders_cubit.dart';
import 'package:matjary/features/orders/presentation/cubit/orders_state.dart';

import '../../helpers/fake_orders_repository.dart';

Future<void> pumpEvents() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

void main() {
  group('OrdersCubit', () {
    late FakeOrdersRepository repository;
    late OrdersCubit cubit;

    setUp(() {
      repository = FakeOrdersRepository();
      cubit = OrdersCubit(
        repository,
        resubscribeDelay: const Duration(milliseconds: 10),
      );
    });

    tearDown(() async {
      await cubit.close();
      await repository.changes.close();
    });

    test('load shows the orders newest first', () async {
      await cubit.load();

      expect(cubit.state.status, OrdersStatus.ready);
      expect(cubit.state.orders.map((order) => order.id), [
        'order-1',
        'order-2',
      ]);
    });

    test('a load failure is the error state, retry recovers', () async {
      repository.failure = const NetworkFailure();
      await cubit.load();

      expect(cubit.state.status, OrdersStatus.error);
      expect(cubit.state.failure, const NetworkFailure());

      repository.failure = null;
      await cubit.load();

      expect(cubit.state.status, OrdersStatus.ready);
      expect(cubit.state.orders, hasLength(2));
    });

    test('a realtime tick silently re-reads the list', () async {
      await cubit.load();
      final callsBefore = repository.fetchOrdersCalls;

      repository.orders = [FakeOrdersRepository.sampleDeliveredSummary];
      repository.changes.add(null);
      await pumpEvents();

      expect(repository.fetchOrdersCalls, callsBefore + 1);
      expect(cubit.state.orders.map((order) => order.id), ['order-2']);
      expect(cubit.state.status, OrdersStatus.ready);
    });

    test('a dropped subscription re-reads and resubscribes', () async {
      await cubit.load();
      final watchBefore = repository.watchCalls;
      final fetchBefore = repository.fetchOrdersCalls;

      repository.changes.addError(StateError('dropped'));
      await pumpEvents();
      // The resubscribe pause is 10ms in this test.
      await Future<void>.delayed(const Duration(milliseconds: 30));
      await pumpEvents();

      expect(repository.fetchOrdersCalls, greaterThan(fetchBefore));
      expect(repository.watchCalls, watchBefore + 1);
    });

    test('a failed silent refresh keeps the visible list', () async {
      await cubit.load();
      repository.failure = const NetworkFailure();

      await cubit.refresh();

      expect(cubit.state.status, OrdersStatus.ready);
      expect(cubit.state.orders, hasLength(2));
      expect(cubit.state.refreshing, isFalse);
    });
  });

  group('OrderDetailsCubit', () {
    late FakeOrdersRepository repository;
    late OrderDetailsCubit cubit;

    OrderDetailsCubit buildCubit({String orderId = 'order-1'}) {
      return OrderDetailsCubit(
        repository,
        orderId,
        pollInterval: const Duration(milliseconds: 20),
        resubscribeDelay: const Duration(milliseconds: 10),
        simulationInterval: const Duration(milliseconds: 10),
      );
    }

    setUp(() {
      repository = FakeOrdersRepository();
      cubit = buildCubit();
    });

    tearDown(() async {
      await cubit.close();
      await repository.changes.close();
    });

    test('load shows the order in full', () async {
      await cubit.load();

      expect(cubit.state.status, OrderDetailsStatus.ready);
      expect(cubit.state.details?.id, 'order-1');
      expect(cubit.state.details?.canSimulateDelivery, isTrue);
    });

    test("another customer's order is a not-found error", () async {
      await cubit.close();
      cubit = buildCubit(orderId: 'someone-elses');
      await cubit.load();

      expect(cubit.state.status, OrderDetailsStatus.error);
      expect(cubit.state.failure, const NotFoundFailure());
    });

    test('a realtime tick re-reads status and courier', () async {
      await cubit.load();
      await repository.simulateCourierStep('order-1');
      await repository.simulateCourierStep('order-1');

      repository.changes.add(null);
      await pumpEvents();

      // Two scripted steps were not set, so the fake repeats
      // its default confirmed; the point is the re-read.
      expect(cubit.state.details?.status, OrderStatus.confirmed);
    });

    test('the safety-net poll re-reads while open', () async {
      await cubit.load();
      final callsBefore = repository.fetchDetailsCalls;

      await Future<void>.delayed(const Duration(milliseconds: 55));
      await pumpEvents();

      expect(repository.fetchDetailsCalls, greaterThan(callsBefore));
    });

    test('cancel returns null and the order shows cancelled', () async {
      await cubit.load();

      final failure = await cubit.cancelOrder();

      expect(failure, isNull);
      expect(repository.lastCancelledOrderId, 'order-1');
      expect(cubit.state.details?.status, OrderStatus.cancelled);
      expect(cubit.state.cancelling, isFalse);
    });

    test('a refused cancel returns its failure', () async {
      repository.cancelFailure = const OrderNotCancellableFailure();
      await cubit.load();

      final failure = await cubit.cancelOrder();

      expect(failure, const OrderNotCancellableFailure());
      expect(cubit.state.details?.status, OrderStatus.pending);
    });

    test('simulation steps until delivered, then stops itself', () async {
      repository = FakeOrdersRepository(
        simulationSteps: const [
          OrderStatus.confirmed,
          OrderStatus.preparing,
          OrderStatus.shipped,
          OrderStatus.delivered,
        ],
      );
      await cubit.close();
      cubit = buildCubit();
      await cubit.load();

      cubit.startSimulation();
      expect(cubit.state.simulating, isTrue);

      // Steps land every 10ms; four steps plus re-reads.
      await Future<void>.delayed(const Duration(milliseconds: 90));
      await pumpEvents();

      expect(cubit.state.details?.status, OrderStatus.delivered);
      expect(cubit.state.simulating, isFalse);
      expect(repository.simulationCalls, 4);
    });

    test('stopping the simulation halts the steps', () async {
      repository = FakeOrdersRepository(
        simulationSteps: const [
          OrderStatus.confirmed,
          OrderStatus.preparing,
          OrderStatus.shipped,
          OrderStatus.shipped,
          OrderStatus.delivered,
        ],
      );
      await cubit.close();
      cubit = buildCubit();
      await cubit.load();

      cubit.startSimulation();
      await Future<void>.delayed(const Duration(milliseconds: 25));
      await pumpEvents();
      cubit.stopSimulation();
      final callsAtStop = repository.simulationCalls;

      await Future<void>.delayed(const Duration(milliseconds: 40));
      await pumpEvents();

      expect(cubit.state.simulating, isFalse);
      expect(repository.simulationCalls, callsAtStop);
    });

    test('a simulation failure stops and explains itself', () async {
      repository.simulationFailure = const SimulationUnavailableFailure();
      await cubit.load();

      cubit.startSimulation();
      await pumpEvents();

      expect(cubit.state.simulating, isFalse);
      expect(
        cubit.state.simulationFailure,
        const SimulationUnavailableFailure(),
      );
    });

    test('a delivered order cannot start the simulation', () async {
      await cubit.close();
      cubit = buildCubit(orderId: 'order-2');
      await cubit.load();

      cubit.startSimulation();
      await pumpEvents();

      expect(cubit.state.simulating, isFalse);
      expect(repository.simulationCalls, 0);
    });
  });
}
