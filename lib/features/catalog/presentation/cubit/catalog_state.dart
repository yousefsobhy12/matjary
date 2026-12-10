import 'package:equatable/equatable.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/catalog/domain/entities/catalog_category.dart';
import 'package:matjary/features/catalog/domain/entities/catalog_query.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';

/// The catalog states: loading, results, no matches and error.
/// Empty is its own state (the query ran fine, it just matched
/// nothing), not an error.
enum CatalogStatus { loading, loaded, empty, error }

class CatalogState extends Equatable {
  const new({
    this.status = CatalogStatus.loading,
    this.categories = const [],
    this.products = const [],
    this.totalCount = 0,
    this.query = const CatalogQuery(),
    this.failure,
    this.isRefreshing = false,
    this.isLoadingMore = false,
    this.loadMoreFailed = false,
    this.searchFocusRequests = 0,
  });

  final CatalogStatus status;

  /// The category chips, loaded once with the first page.
  final List<CatalogCategory> categories;

  /// Every product loaded so far for [query], across pages.
  final List<ProductSummary> products;

  /// Every product matching [query], across all pages.
  final int totalCount;

  /// The query [products] answer. While a new query loads, the
  /// previous results stay on screen under it.
  final CatalogQuery query;

  /// The last load failure: shown as the error state on first
  /// load, or as a transient message when a reload fails over
  /// results that are already on screen.
  final Failure? failure;

  /// A reload over visible results (pull-to-refresh, a filter
  /// change): the grid stays instead of blanking to a skeleton.
  final bool isRefreshing;

  /// The next page is on its way (infinite scroll).
  final bool isLoadingMore;

  /// The next page failed: the grid footer offers a retry instead
  /// of silently stopping.
  final bool loadMoreFailed;

  /// Bumped when the home search bar asks the catalog to focus
  /// its search field. A counter, so asking twice focuses twice
  /// and returning to the tab later does not refocus.
  final int searchFocusRequests;

  bool get hasMore => products.length < totalCount;

  CatalogState copyWith({
    CatalogStatus? status,
    List<CatalogCategory>? categories,
    List<ProductSummary>? products,
    int? totalCount,
    CatalogQuery? query,
    Failure? failure,
    bool? isRefreshing,
    bool? isLoadingMore,
    bool? loadMoreFailed,
    int? searchFocusRequests,
    bool clearFailure = false,
  }) {
    return CatalogState(
      status: status ?? this.status,
      categories: categories ?? this.categories,
      products: products ?? this.products,
      totalCount: totalCount ?? this.totalCount,
      query: query ?? this.query,
      failure: clearFailure ? null : failure ?? this.failure,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
      searchFocusRequests: searchFocusRequests ?? this.searchFocusRequests,
    );
  }

  @override
  List<Object?> get props => [
    status,
    categories,
    products,
    totalCount,
    query,
    failure,
    isRefreshing,
    isLoadingMore,
    loadMoreFailed,
    searchFocusRequests,
  ];
}
