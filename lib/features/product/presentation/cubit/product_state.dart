import 'package:equatable/equatable.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/catalog/domain/entities/product_summary.dart';
import 'package:matjary/features/product/domain/entities/product_details.dart';

enum ProductStatus { loading, loaded, error }

class ProductState extends Equatable {
  const new({
    this.status = ProductStatus.loading,
    this.details,
    this.similarProducts = const [],
    this.selectedVariant,
    this.failure,
  });

  final ProductStatus status;
  final ProductDetails? details;

  /// Same-category products, best rated first, without this
  /// product. Empty when the category has nothing else (or the
  /// similar read failed — the product itself still shows).
  final List<ProductSummary> similarProducts;

  /// The chosen variant. Null for plain products and when every
  /// variant is out of stock.
  final ProductVariant? selectedVariant;

  final Failure? failure;

  ProductState copyWith({
    ProductStatus? status,
    ProductDetails? details,
    List<ProductSummary>? similarProducts,
    ProductVariant? selectedVariant,
    Failure? failure,
    bool clearFailure = false,
  }) {
    return ProductState(
      status: status ?? this.status,
      details: details ?? this.details,
      similarProducts: similarProducts ?? this.similarProducts,
      selectedVariant: selectedVariant ?? this.selectedVariant,
      failure: clearFailure ? null : failure ?? this.failure,
    );
  }

  @override
  List<Object?> get props => [
    status,
    details,
    similarProducts,
    selectedVariant,
    failure,
  ];
}
