import 'dart:async';
import 'dart:io';

import 'package:fpdart/fpdart.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/catalog/data/datasources/catalog_remote_data_source.dart';
import 'package:matjary/features/catalog/domain/entities/catalog_category.dart';
import 'package:matjary/features/catalog/domain/entities/catalog_query.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';
import 'package:matjary/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

/// [CatalogRepository] over a [CatalogRemoteDataSource], mapping
/// every backend error to a typed [Failure].
///
/// A `null` data source means the app was run without its Supabase
/// defines: catalog reads report [ConfigurationFailure] and the
/// home screen shows it with a retry instead of crashing.
class CatalogRepositoryImpl implements CatalogRepository {
  new(this._dataSource);

  final CatalogRemoteDataSource? _dataSource;

  @override
  bool get isConfigured => _dataSource != null;

  @override
  Future<Either<Failure, List<CatalogCategory>>> fetchCategories() {
    return _guard((dataSource) => dataSource.fetchCategories());
  }

  @override
  Future<Either<Failure, List<ProductSummary>>> fetchFeaturedProducts({
    int limit = 10,
  }) {
    return _guard(
      (dataSource) => dataSource.fetchFeaturedProducts(limit: limit),
    );
  }

  @override
  Future<Either<Failure, List<ProductSummary>>> fetchNewArrivals({
    int limit = 12,
  }) {
    return _guard((dataSource) => dataSource.fetchNewArrivals(limit: limit));
  }

  @override
  Future<Either<Failure, ProductPage>> fetchProducts(CatalogQuery query) {
    return _guard((dataSource) => dataSource.fetchProducts(query));
  }

  Future<Either<Failure, T>> _guard<T>(
    Future<T> Function(CatalogRemoteDataSource dataSource) action,
  ) async {
    final dataSource = _dataSource;
    if (dataSource == null) return const Left(ConfigurationFailure());
    try {
      return Right(await action(dataSource));
    } on Object catch (error) {
      return Left(mapCatalogError(error));
    }
  }
}

/// Translates a backend error into the failure the UI can explain.
/// Anything unrecognized becomes [UnexpectedFailure] — the raw
/// message is never shown to the user.
Failure mapCatalogError(Object error) {
  if (error is SocketException || error is TimeoutException) {
    return const NetworkFailure();
  }
  if (error is supabase.PostgrestException) {
    return const ServerFailure();
  }
  // Transport failures from the HTTP layer surface as generic
  // exceptions whose type name is the only stable signal.
  final typeName = error.runtimeType.toString();
  if (typeName == 'ClientException' || typeName == '_ClientSocketException') {
    return const NetworkFailure();
  }
  return const UnexpectedFailure();
}
