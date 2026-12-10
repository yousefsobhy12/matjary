import 'package:equatable/equatable.dart';

/// One purchasable variant of a product (a size, a color, or both).
///
/// [priceDelta] is added to the product's base price; it may be
/// negative, but the backend rejects a resulting unit price below
/// zero when an order is placed. Stock is the variant's own: a
/// variant at zero is unavailable even when other variants remain.
class ProductVariant extends Equatable {
  const new({
    required this.id,
    required this.sku,
    required this.priceDelta,
    required this.stock,
    this.size,
    this.colorAr,
    this.colorEn,
  });

  final String id;
  final String sku;
  final String? size;
  final String? colorAr;
  final String? colorEn;
  final double priceDelta;
  final int stock;

  bool get isAvailable => stock > 0;

  String? colorFor({required bool isArabic}) => isArabic ? colorAr : colorEn;

  /// The chip label: size and color joined, whichever exist. The
  /// backend guarantees at least one of them.
  String labelFor({required bool isArabic}) {
    final color = colorFor(isArabic: isArabic);
    return [?size, ?color].join(' · ');
  }

  @override
  List<Object?> get props => [
    id,
    sku,
    size,
    colorAr,
    colorEn,
    priceDelta,
    stock,
  ];
}

/// A product in full, as the details screen shows it: description,
/// the ordered image gallery and the variants, on top of what list
/// screens already carry.
///
/// Prices are EGP amounts for display only; anything that charges
/// money is computed server-side from the database.
class ProductDetails extends Equatable {
  const new({
    required this.id,
    required this.categoryId,
    required this.slug,
    required this.nameAr,
    required this.nameEn,
    required this.descriptionAr,
    required this.descriptionEn,
    required this.price,
    required this.stock,
    required this.rating,
    required this.ratingCount,
    required this.isFeatured,
    this.compareAtPrice,
    this.categoryNameAr,
    this.categoryNameEn,
    this.imageUrls = const [],
    this.variants = const [],
  });

  final String id;
  final String categoryId;
  final String slug;
  final String nameAr;
  final String nameEn;
  final String descriptionAr;
  final String descriptionEn;

  /// Base selling price in EGP, before any variant delta.
  final double price;

  /// Price before the discount, when the product is on offer.
  final double? compareAtPrice;

  /// Total availability across variants (the only stock figure for
  /// products without variants).
  final int stock;

  /// Average rating, 0 to 5.
  final double rating;
  final int ratingCount;
  final bool isFeatured;

  final String? categoryNameAr;
  final String? categoryNameEn;

  /// Gallery image URLs in the store's display order
  /// (`product_images.sort_order`), already resolved by the data
  /// layer from storage paths.
  final List<String> imageUrls;

  /// Active variants in backend order. Empty for plain products.
  final List<ProductVariant> variants;

  String nameFor({required bool isArabic}) => isArabic ? nameAr : nameEn;

  String descriptionFor({required bool isArabic}) =>
      isArabic ? descriptionAr : descriptionEn;

  String? categoryNameFor({required bool isArabic}) =>
      isArabic ? categoryNameAr : categoryNameEn;

  bool get hasVariants => variants.isNotEmpty;

  /// The variant selected before the user touches anything: the
  /// first available one, so the price and stock on screen belong
  /// to something actually buyable. Null when there are no
  /// variants, or when every variant is out of stock.
  ProductVariant? get defaultVariant {
    for (final variant in variants) {
      if (variant.isAvailable) return variant;
    }
    return null;
  }

  /// What [variant] costs: base price plus its delta, never below
  /// zero. Without a variant, the base price.
  double priceFor(ProductVariant? variant) {
    final total = price + (variant?.priceDelta ?? 0);
    return total < 0 ? 0 : total;
  }

  /// The crossed-out price for [variant]. The delta applies to it
  /// too, so the amount saved stays the same across variants
  /// instead of the discount quietly shrinking on pricier ones.
  double? compareAtPriceFor(ProductVariant? variant) {
    final compareAt = compareAtPrice;
    if (compareAt == null) return null;
    final total = compareAt + (variant?.priceDelta ?? 0);
    return total > priceFor(variant) ? total : null;
  }

  /// Whole-percent discount for [variant], or null when not on
  /// offer (or the discount rounds to nothing).
  int? discountPercentFor(ProductVariant? variant) {
    final compareAt = compareAtPriceFor(variant);
    if (compareAt == null) return null;
    final percent = ((compareAt - priceFor(variant)) / compareAt * 100).round();
    return percent > 0 ? percent : null;
  }

  /// The stock figure to show for [variant]: its own when a
  /// variant is selected, the product total otherwise. When
  /// variants exist but none is available, that total is still
  /// reported by the backend, so availability is decided by
  /// [isAvailableFor], not by this number alone.
  int stockFor(ProductVariant? variant) => variant?.stock ?? stock;

  bool isAvailableFor(ProductVariant? variant) {
    if (variant != null) return variant.isAvailable;
    if (hasVariants) return defaultVariant != null;
    return stock > 0;
  }

  @override
  List<Object?> get props => [
    id,
    categoryId,
    slug,
    nameAr,
    nameEn,
    descriptionAr,
    descriptionEn,
    price,
    compareAtPrice,
    stock,
    rating,
    ratingCount,
    isFeatured,
    categoryNameAr,
    categoryNameEn,
    imageUrls,
    variants,
  ];
}
