import 'package:fpdart/fpdart.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/product/domain/entities/product_details.dart';

/// Read access to a single product in full.
///
/// Browsing is open to guests: row level security exposes active
/// products, their images and their active variants to everyone.
/// Similar products come from the catalog repository (same
/// category, top rated), so this stays a one-product read.
abstract interface class ProductRepository {
  /// False when the app was run without its Supabase defines: the
  /// details screen then explains the missing configuration with a
  /// retry instead of crashing.
  bool get isConfigured;

  /// The active product [productId] with its gallery and variants,
  /// or [NotFoundFailure] when it does not exist or is inactive.
  Future<Either<Failure, ProductDetails>> fetchProductDetails(String productId);
}
