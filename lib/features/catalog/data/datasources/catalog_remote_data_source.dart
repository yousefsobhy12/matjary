import 'package:matjary/features/catalog/domain/entities/catalog_category.dart';
import 'package:matjary/features/catalog/domain/entities/catalog_query.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';

/// The backend calls behind the catalog repository.
///
/// Implementations throw the backend's own exceptions; the
/// repository maps them to typed failures. Splitting this out keeps
/// the mapping testable with a fake instead of a live backend.
abstract interface class CatalogRemoteDataSource {
  Future<List<CatalogCategory>> fetchCategories();

  Future<List<ProductSummary>> fetchFeaturedProducts({required int limit});

  Future<List<ProductSummary>> fetchNewArrivals({required int limit});

  Future<ProductPage> fetchProducts(CatalogQuery query);
}
