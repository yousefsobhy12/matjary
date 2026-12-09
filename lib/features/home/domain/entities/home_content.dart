import 'package:equatable/equatable.dart';
import 'package:matjary/features/catalog/domain/entities/catalog_category.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';

/// Everything the home screen shows, loaded as one unit so the
/// screen has a single loading / empty / error story instead of
/// three sections failing independently.
class HomeContent extends Equatable {
  const new({
    required this.categories,
    required this.featuredProducts,
    required this.newArrivals,
  });

  final List<CatalogCategory> categories;
  final List<ProductSummary> featuredProducts;
  final List<ProductSummary> newArrivals;

  /// True when the store has nothing to show at all yet. A single
  /// empty section is simply hidden; only a fully empty home gets
  /// the empty state.
  bool get isEmpty =>
      categories.isEmpty && featuredProducts.isEmpty && newArrivals.isEmpty;

  @override
  List<Object?> get props => [categories, featuredProducts, newArrivals];
}
