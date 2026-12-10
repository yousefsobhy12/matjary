import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matjary/features/catalog/domain/entities/catalog_query.dart';
import 'package:matjary/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:matjary/features/catalog/presentation/cubit/catalog_state.dart';

/// The catalog tab: search, category, price, availability and
/// rating filters, sorting, and pagination over the real catalog.
///
/// One instance lives above the whole app (like the auth cubit):
/// the home search bar and category tiles drive the same catalog
/// the tab shows, so tapping a category on Home opens the catalog
/// already filtered to it. Loading is lazy — nothing is fetched
/// until the catalog is first opened or driven from Home.
///
/// Every query change restarts from the first page and keeps the
/// previous results on screen while it loads; a failed change
/// keeps them and reverts the query, so the chips never claim a
/// filter the grid is not showing. Responses are generation
/// checked, so a slow earlier search cannot overwrite a newer one.
class CatalogCubit extends Cubit<CatalogState> {
  new(this._repository) : super(const CatalogState());

  final CatalogRepository _repository;

  bool _started = false;
  bool _categoriesLoaded = false;
  int _generation = 0;

  /// Loads the catalog the first time it is opened. Later calls
  /// are no-ops: the tab keeps its search and filters between
  /// visits, like the big store apps.
  Future<void> ensureLoaded() async {
    if (_started) return;
    _started = true;
    await _loadFirstPage(state.query);
  }

  /// Retries after an error, or reloads the current query.
  Future<void> retry() => _loadFirstPage(state.query);

  /// Pull-to-refresh: the same query, fresh first page.
  Future<void> refresh() => _loadFirstPage(state.query, refreshing: true);

  /// The home search bar: open the catalog with the keyboard up.
  void requestSearchFocus() {
    emit(state.copyWith(searchFocusRequests: state.searchFocusRequests + 1));
    unawaited(ensureLoaded());
  }

  Future<void> search(String searchText) {
    if (searchText == state.query.searchText && _started) {
      return Future.value();
    }
    _started = true;
    return _loadFirstPage(
      state.query.copyWith(searchText: searchText, page: 0),
    );
  }

  /// Selects a category chip, or clears it with null. Also the
  /// home category tiles' entry point.
  Future<void> selectCategory(String? categoryId) {
    if (categoryId == state.query.categoryId &&
        state.status != CatalogStatus.error) {
      return ensureLoaded();
    }
    _started = true;
    return _loadFirstPage(
      state.query.copyWith(categoryId: categoryId, page: 0),
    );
  }

  Future<void> setSort(CatalogSort sort) {
    if (sort == state.query.sort) return Future.value();
    return _loadFirstPage(state.query.copyWith(sort: sort, page: 0));
  }

  /// Applies the filter sheet in one request, not one per control.
  Future<void> applyFilters({
    required double? minPrice,
    required double? maxPrice,
    required bool inStockOnly,
    required double? minRating,
  }) {
    return _loadFirstPage(
      state.query.copyWith(
        minPrice: minPrice,
        maxPrice: maxPrice,
        inStockOnly: inStockOnly,
        minRating: minRating,
        page: 0,
      ),
    );
  }

  /// Back to the whole catalog: search, category and filters off.
  /// The sort stays — it is a preference, not a restriction.
  Future<void> clearAll() {
    return _loadFirstPage(
      CatalogQuery(sort: state.query.sort, pageSize: state.query.pageSize),
    );
  }

  /// The next page, appended. Guarded so fast scrolling fires one
  /// request, and a failure leaves a retry in the grid footer.
  Future<void> loadMore() async {
    if (state.isLoadingMore ||
        state.isRefreshing ||
        !state.hasMore ||
        state.status != CatalogStatus.loaded) {
      return;
    }
    final generation = _generation;
    final nextQuery = state.query.copyWith(page: state.query.page + 1);
    emit(
      state.copyWith(
        isLoadingMore: true,
        loadMoreFailed: false,
        clearFailure: true,
      ),
    );

    final result = await _repository.fetchProducts(nextQuery);
    if (isClosed || generation != _generation) return;

    result.fold(
      (failure) => emit(
        state.copyWith(
          isLoadingMore: false,
          loadMoreFailed: true,
          failure: failure,
        ),
      ),
      (page) => emit(
        state.copyWith(
          products: [...state.products, ...page.products],
          totalCount: page.totalCount,
          query: nextQuery,
          isLoadingMore: false,
        ),
      ),
    );
  }

  Future<void> _loadFirstPage(
    CatalogQuery query, {
    bool refreshing = false,
  }) async {
    final generation = ++_generation;
    final hasResults = state.products.isNotEmpty;
    final previousQuery = state.query;
    emit(
      state.copyWith(
        status: hasResults || refreshing
            ? state.status == CatalogStatus.error
                  ? CatalogStatus.loading
                  : state.status
            : CatalogStatus.loading,
        query: query.copyWith(page: 0),
        isRefreshing: hasResults || refreshing,
        isLoadingMore: false,
        loadMoreFailed: false,
        clearFailure: true,
      ),
    );

    // Categories ride along until they have loaded once; a
    // categories failure alone never blocks the products.
    final categoriesFuture = _categoriesLoaded
        ? null
        : _repository.fetchCategories();
    final productsResult = await _repository.fetchProducts(
      query.copyWith(page: 0),
    );
    final categoriesResult = await categoriesFuture;
    if (isClosed || generation != _generation) return;

    var categories = state.categories;
    if (categoriesResult != null) {
      categoriesResult.fold((_) {}, (loaded) {
        categories = loaded;
        _categoriesLoaded = true;
      });
    }

    productsResult.fold(
      (failure) => emit(
        state.copyWith(
          status: hasResults ? state.status : CatalogStatus.error,
          categories: categories,
          // The grid still answers the previous query; say so.
          query: hasResults ? previousQuery : query.copyWith(page: 0),
          failure: failure,
          isRefreshing: false,
        ),
      ),
      (page) => emit(
        state.copyWith(
          status: page.products.isEmpty
              ? CatalogStatus.empty
              : CatalogStatus.loaded,
          categories: categories,
          products: page.products,
          totalCount: page.totalCount,
          query: query.copyWith(page: 0),
          isRefreshing: false,
          clearFailure: true,
        ),
      ),
    );
  }
}
