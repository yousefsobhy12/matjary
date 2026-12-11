import 'package:fpdart/fpdart.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/catalog/data/repositories/catalog_repository_impl.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';
import 'package:matjary/features/wishlist/data/datasources/wishlist_remote_data_source.dart';
import 'package:matjary/features/wishlist/domain/repositories/wishlist_repository.dart';

/// [WishlistRepository] over a [WishlistRemoteDataSource], mapping
/// every backend error to a typed [Failure] with the same rules as
/// the catalog reads.
///
/// A `null` data source means the app was run without its Supabase
/// defines: wishlist reads report [ConfigurationFailure] and the
/// screen shows it with a retry instead of crashing.
class WishlistRepositoryImpl implements WishlistRepository {
  new(this._dataSource);

  final WishlistRemoteDataSource? _dataSource;

  @override
  bool get isConfigured => _dataSource != null;

  @override
  Future<Either<Failure, List<ProductSummary>>> fetchSavedProducts() {
    return _guard((dataSource) => dataSource.fetchSavedProducts());
  }

  @override
  Future<Either<Failure, Set<String>>> fetchSavedProductIds() {
    return _guard((dataSource) => dataSource.fetchSavedProductIds());
  }

  @override
  Future<Either<Failure, Unit>> addToWishlist(String productId) async {
    final result = await _guard(
      (dataSource) => dataSource.addToWishlist(productId),
    );
    return result.map((_) => unit);
  }

  @override
  Future<Either<Failure, Unit>> removeFromWishlist(String productId) async {
    final result = await _guard(
      (dataSource) => dataSource.removeFromWishlist(productId),
    );
    return result.map((_) => unit);
  }

  Future<Either<Failure, T>> _guard<T>(
    Future<T> Function(WishlistRemoteDataSource dataSource) action,
  ) async {
    final dataSource = _dataSource;
    if (dataSource == null) return const Left(ConfigurationFailure());
    try {
      return Right(await action(dataSource));
    } on WishlistNotSignedInException {
      return const Left(SessionExpiredFailure());
    } on Object catch (error) {
      return Left(mapCatalogError(error));
    }
  }
}
