import 'package:fpdart/fpdart.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/catalog/data/repositories/catalog_repository_impl.dart';
import 'package:matjary/features/orders/data/datasources/orders_remote_data_source.dart';
import 'package:matjary/features/orders/domain/entities/order.dart';
import 'package:matjary/features/orders/domain/repositories/orders_repository.dart';

/// [OrdersRepository] over an [OrdersRemoteDataSource],
/// mapping every backend error to a typed [Failure].
///
/// The order RPC codes map one-to-one to failures the orders
/// screens explain; anything unrecognized falls back to the
/// shared catalog mapping, and the raw backend message never
/// reaches the UI.
///
/// A `null` data source means the app was run without its
/// Supabase defines: orders report [ConfigurationFailure] and
/// the screens show it with a retry instead of crashing.
class OrdersRepositoryImpl implements OrdersRepository {
  new(this._dataSource);

  final OrdersRemoteDataSource? _dataSource;

  @override
  bool get isConfigured => _dataSource != null;

  @override
  Future<Either<Failure, List<OrderSummary>>> fetchOrders() {
    return _guard((dataSource) => dataSource.fetchOrders());
  }

  @override
  Future<Either<Failure, OrderDetails>> fetchOrderDetails(String orderId) {
    return _guard((dataSource) async {
      final details = await dataSource.fetchOrderDetails(orderId);
      if (details == null) throw const OrderRpcException('order_not_found');
      return details;
    });
  }

  @override
  Stream<void> watchOrders() {
    final dataSource = _dataSource;
    if (dataSource == null) {
      return Stream<void>.error(const ConfigurationFailure());
    }
    try {
      return dataSource.watchOrders();
    } on OrdersNotSignedInException {
      return Stream<void>.error(const SessionExpiredFailure());
    }
  }

  @override
  Stream<void> watchOrder(String orderId) {
    final dataSource = _dataSource;
    if (dataSource == null) {
      return Stream<void>.error(const ConfigurationFailure());
    }
    try {
      return dataSource.watchOrder(orderId);
    } on OrdersNotSignedInException {
      return Stream<void>.error(const SessionExpiredFailure());
    }
  }

  @override
  Future<Either<Failure, Unit>> cancelOrder(String orderId) async {
    final result = await _guard(
      (dataSource) => dataSource.cancelOrder(orderId),
    );
    return result.map((_) => unit);
  }

  @override
  Future<Either<Failure, OrderStatus>> simulateCourierStep(String orderId) {
    return _guard((dataSource) => dataSource.simulateCourierStep(orderId));
  }

  Future<Either<Failure, T>> _guard<T>(
    Future<T> Function(OrdersRemoteDataSource dataSource) action,
  ) async {
    final dataSource = _dataSource;
    if (dataSource == null) return const Left(ConfigurationFailure());
    try {
      return Right(await action(dataSource));
    } on OrdersNotSignedInException {
      return const Left(SessionExpiredFailure());
    } on OrderRpcException catch (error) {
      return Left(mapOrderRpcCode(error.code));
    } on Object catch (error) {
      return Left(mapCatalogError(error));
    }
  }
}

/// The failure for one stable order RPC error code (see the
/// S4/S13 migrations). Codes with no orders-specific
/// explanation stay a server failure.
Failure mapOrderRpcCode(String code) {
  return switch (code) {
    'not_authenticated' => const SessionExpiredFailure(),
    'order_not_found' => const NotFoundFailure(),
    'order_not_cancellable' => const OrderNotCancellableFailure(),
    'simulation_not_available' => const SimulationUnavailableFailure(),
    _ => const ServerFailure(),
  };
}
