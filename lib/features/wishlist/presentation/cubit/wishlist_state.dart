import 'package:equatable/equatable.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';

/// The wishlist states: loading, saved products, nothing saved
/// yet, and error. Empty is its own state (the account simply
/// has not saved anything), not an error.
enum WishlistStatus { loading, loaded, empty, error }

class WishlistState extends Equatable {
  const new({
    this.status = WishlistStatus.loading,
    this.products = const [],
    this.savedIds = const {},
    this.failure,
    this.isRefreshing = false,
    this.togglingIds = const {},
  });

  final WishlistStatus status;

  /// The saved products, newest saved first.
  final List<ProductSummary> products;

  /// Every saved product id, also while the wishlist tab itself
  /// has never opened — the hearts on cards and the product page
  /// read this, not [products].
  final Set<String> savedIds;

  /// The last load failure: shown as the error state, or as a
  /// transient message when a reload fails over saved products
  /// already on screen.
  final Failure? failure;

  /// A reload over visible products (pull-to-refresh): the grid
  /// stays instead of blanking to a skeleton.
  final bool isRefreshing;

  /// Products whose save/remove request is in flight; their
  /// hearts stay inert until it lands, so a double tap cannot
  /// queue two opposite writes.
  final Set<String> togglingIds;

  bool isSaved(String productId) => savedIds.contains(productId);

  bool isToggling(String productId) => togglingIds.contains(productId);

  WishlistState copyWith({
    WishlistStatus? status,
    List<ProductSummary>? products,
    Set<String>? savedIds,
    Failure? failure,
    bool? isRefreshing,
    Set<String>? togglingIds,
    bool clearFailure = false,
  }) {
    return WishlistState(
      status: status ?? this.status,
      products: products ?? this.products,
      savedIds: savedIds ?? this.savedIds,
      failure: clearFailure ? null : failure ?? this.failure,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      togglingIds: togglingIds ?? this.togglingIds,
    );
  }

  @override
  List<Object?> get props => [
    status,
    products,
    savedIds,
    failure,
    isRefreshing,
    togglingIds,
  ];
}
