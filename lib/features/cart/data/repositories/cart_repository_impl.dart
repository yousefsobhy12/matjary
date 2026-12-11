import 'package:fpdart/fpdart.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/cart/data/datasources/cart_remote_data_source.dart';
import 'package:matjary/features/cart/domain/entities/cart.dart';
import 'package:matjary/features/cart/domain/repositories/cart_repository.dart';
import 'package:matjary/features/catalog/data/repositories/catalog_repository_impl.dart';

/// [CartRepository] over a [CartRemoteDataSource], mapping every
/// backend error to a typed [Failure] with the same rules as the
/// catalog and wishlist reads.
///
/// A `null` data source means the app was run without its Supabase
/// defines: cart reads report [ConfigurationFailure] and the
/// screen shows it with a retry instead of crashing.
class CartRepositoryImpl implements CartRepository {
  new(this._dataSource);

  final CartRemoteDataSource? _dataSource;

  @override
  bool get isConfigured => _dataSource != null;

  @override
  Future<Either<Failure, List<CartLine>>> fetchCart() {
    return _guard((dataSource) => dataSource.fetchCart());
  }

  @override
  Future<Either<Failure, Unit>> addToCart(
    String productId, {
    String? variantId,
    int quantity = 1,
  }) async {
    final result = await _guard(
      (dataSource) => dataSource.addToCart(
        productId,
        variantId: variantId,
        quantity: quantity,
      ),
    );
    return result.map((_) => unit);
  }

  @override
  Future<Either<Failure, Unit>> updateQuantity(
    String lineId,
    int quantity,
  ) async {
    final result = await _guard(
      (dataSource) => dataSource.updateQuantity(lineId, quantity),
    );
    return result.map((_) => unit);
  }

  @override
  Future<Either<Failure, Unit>> removeFromCart(String lineId) async {
    final result = await _guard(
      (dataSource) => dataSource.removeFromCart(lineId),
    );
    return result.map((_) => unit);
  }

  @override
  Future<Either<Failure, PromoValidation>> validatePromo(
    String code,
    double subtotal,
  ) {
    return _guard((dataSource) => dataSource.validatePromo(code, subtotal));
  }

  Future<Either<Failure, T>> _guard<T>(
    Future<T> Function(CartRemoteDataSource dataSource) action,
  ) async {
    final dataSource = _dataSource;
    if (dataSource == null) return const Left(ConfigurationFailure());
    try {
      return Right(await action(dataSource));
    } on CartNotSignedInException {
      return const Left(SessionExpiredFailure());
    } on Object catch (error) {
      return Left(mapCatalogError(error));
    }
  }
}
