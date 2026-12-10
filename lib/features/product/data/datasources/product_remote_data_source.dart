import 'package:matjary/features/product/domain/entities/product_details.dart';

/// Thrown by a [ProductRemoteDataSource] when the product does not
/// exist or is inactive; the repository maps it to a typed
/// `NotFoundFailure`.
class ProductNotFoundException implements Exception {
  const new(this.productId);

  final String productId;

  @override
  String toString() => 'ProductNotFoundException($productId)';
}

/// The backend call behind the product repository.
///
/// Implementations throw the backend's own exceptions; the
/// repository maps them to typed failures. Splitting this out
/// keeps the mapping testable with a fake instead of a live
/// backend.
abstract interface class ProductRemoteDataSource {
  Future<ProductDetails> fetchProductDetails(String productId);
}
