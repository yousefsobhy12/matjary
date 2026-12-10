import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matjary/features/catalog/domain/entities/catalog_query.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';
import 'package:matjary/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:matjary/features/product/domain/entities/product_details.dart';
import 'package:matjary/features/product/domain/repositories/product_repository.dart';
import 'package:matjary/features/product/presentation/cubit/product_state.dart';

/// One product's details screen: the product in full, the chosen
/// variant, and similar products from the same category.
///
/// A fresh cubit per visit (factory in DI), so the selection and
/// gallery never leak between products. Similar products are a
/// best-effort extra: if that read fails the product still shows,
/// just without the rail.
class ProductCubit extends Cubit<ProductState> {
  new(this._productRepository, this._catalogRepository, this._productId)
    : super(const ProductState());

  final ProductRepository _productRepository;
  final CatalogRepository _catalogRepository;
  final String _productId;

  bool _isLoading = false;

  Future<void> load() async {
    if (_isLoading || isClosed) return;
    _isLoading = true;
    emit(state.copyWith(status: ProductStatus.loading, clearFailure: true));

    final result = await _productRepository.fetchProductDetails(_productId);
    if (isClosed) return;

    await result.fold(
      (failure) async {
        _isLoading = false;
        emit(state.copyWith(status: ProductStatus.error, failure: failure));
      },
      (details) async {
        final similar = await _fetchSimilar(details);
        _isLoading = false;
        if (isClosed) return;
        emit(
          ProductState(
            status: ProductStatus.loaded,
            details: details,
            similarProducts: similar,
            selectedVariant: details.defaultVariant,
          ),
        );
      },
    );
  }

  /// Picks [variant]. Unavailable variants cannot be picked: their
  /// chips are disabled, and this guard keeps that rule in the
  /// cubit too.
  void selectVariant(ProductVariant variant) {
    if (!variant.isAvailable) return;
    if (state.selectedVariant == variant) return;
    emit(state.copyWith(selectedVariant: variant));
  }

  Future<List<ProductSummary>> _fetchSimilar(ProductDetails details) async {
    final result = await _catalogRepository.fetchProducts(
      CatalogQuery(
        categoryId: details.categoryId,
        sort: CatalogSort.topRated,
        // One extra, because this product itself is filtered out.
        pageSize: 11,
      ),
    );
    final similar = result.fold(
      (_) => const <ProductSummary>[],
      (page) => [
        for (final product in page.products)
          if (product.id != details.id) product,
      ].take(10).toList(),
    );
    return similar;
  }
}
