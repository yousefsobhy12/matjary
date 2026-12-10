import 'package:fpdart/fpdart.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/catalog/domain/entities/catalog_category.dart';
import 'package:matjary/features/catalog/domain/entities/catalog_query.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';

/// Read access to the store catalog.
///
/// Browsing is open to guests: row level security exposes active
/// categories and products to everyone and forbids catalog writes
/// from the app. Every operation returns `Either<Failure, T>`;
/// backend errors are mapped to typed failures in the data layer.
abstract interface class CatalogRepository {
  /// False when the app was run without its Supabase defines: the
  /// home screen then explains the missing configuration with a
  /// retry instead of crashing.
  bool get isConfigured;

  /// Active categories in the store's display order.
  Future<Either<Failure, List<CatalogCategory>>> fetchCategories();

  /// Featured active products, best rated first.
  Future<Either<Failure, List<ProductSummary>>> fetchFeaturedProducts({
    int limit = 10,
  });

  /// Most recently added active products first.
  Future<Either<Failure, List<ProductSummary>>> fetchNewArrivals({
    int limit = 12,
  });

  /// One page of the catalog for [query]: search, category, price,
  /// availability and rating filters, the chosen sort, and the
  /// total match count for pagination.
  Future<Either<Failure, ProductPage>> fetchProducts(CatalogQuery query);
}
