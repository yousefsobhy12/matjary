import 'package:equatable/equatable.dart';

/// A product as list screens show it: name, price, rating, stock and
/// the primary image. The full product (description, gallery,
/// variants) lands with the product-details session.
///
/// Prices are EGP amounts for display only. Anything that charges
/// money is computed server-side from the database (see
/// `docs/backend.md`), never from these doubles.
class ProductSummary extends Equatable {
  const new({
    required this.id,
    required this.categoryId,
    required this.slug,
    required this.nameAr,
    required this.nameEn,
    required this.price,
    required this.stock,
    required this.rating,
    required this.ratingCount,
    required this.isFeatured,
    this.compareAtPrice,
    this.imageUrl,
    this.createdAt,
  });

  final String id;
  final String categoryId;
  final String slug;
  final String nameAr;
  final String nameEn;

  /// Current selling price in EGP.
  final double price;

  /// Price before the discount, when the product is on offer. The
  /// backend guarantees it is greater than [price] when present.
  final double? compareAtPrice;

  /// Total availability across variants.
  final int stock;

  /// Average rating, 0 to 5.
  final double rating;
  final int ratingCount;
  final bool isFeatured;

  /// Public URL of the first product image, resolved by the data
  /// layer from its storage path.
  final String? imageUrl;

  final DateTime? createdAt;

  String nameFor({required bool isArabic}) => isArabic ? nameAr : nameEn;

  bool get isOutOfStock => stock <= 0;

  /// Whole-percent discount for the offer badge, or null when the
  /// product is not discounted (or the discount rounds to nothing).
  int? get discountPercent {
    final compareAt = compareAtPrice;
    if (compareAt == null || compareAt <= price) return null;
    final percent = ((compareAt - price) / compareAt * 100).round();
    return percent > 0 ? percent : null;
  }

  @override
  List<Object?> get props => [
    id,
    categoryId,
    slug,
    nameAr,
    nameEn,
    price,
    compareAtPrice,
    stock,
    rating,
    ratingCount,
    isFeatured,
    imageUrl,
    createdAt,
  ];
}
