import 'package:fpdart/fpdart.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/catalog/data/repositories/catalog_repository_impl.dart';
import 'package:matjary/features/product/data/datasources/product_remote_data_source.dart';
import 'package:matjary/features/product/domain/entities/product_details.dart';
import 'package:matjary/features/product/domain/repositories/product_repository.dart';

/// [ProductRepository] over a [ProductRemoteDataSource], mapping
/// every backend error to a typed [Failure] with the same rules as
/// the catalog reads.
///
/// A `null` data source means the app was run without its Supabase
/// defines: details report [ConfigurationFailure] and the screen
/// shows it with a retry instead of crashing.
class ProductRepositoryImpl implements ProductRepository {
  new(this._dataSource);

  final ProductRemoteDataSource? _dataSource;

  @override
  bool get isConfigured => _dataSource != null;

  @override
  Future<Either<Failure, ProductDetails>> fetchProductDetails(
    String productId,
  ) async {
    final dataSource = _dataSource;
    if (dataSource == null) return const Left(ConfigurationFailure());
    try {
      return Right(await dataSource.fetchProductDetails(productId));
    } on ProductNotFoundException {
      return const Left(NotFoundFailure());
    } on Object catch (error) {
      return Left(mapCatalogError(error));
    }
  }
}
