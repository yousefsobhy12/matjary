import 'package:equatable/equatable.dart';

/// A store category, as the catalog screens need it.
///
/// Names come in Arabic and English pairs from the backend; the UI
/// picks by locale instead of the data layer guessing a language.
class CatalogCategory extends Equatable {
  const new({
    required this.id,
    required this.slug,
    required this.nameAr,
    required this.nameEn,
    required this.sortOrder,
    this.imageUrl,
  });

  final String id;
  final String slug;
  final String nameAr;
  final String nameEn;

  /// Display order chosen by the store, ascending.
  final int sortOrder;

  /// Public image URL, already resolved by the data layer from the
  /// storage path. Null when the category has no image.
  final String? imageUrl;

  String nameFor({required bool isArabic}) => isArabic ? nameAr : nameEn;

  @override
  List<Object?> get props => [id, slug, nameAr, nameEn, sortOrder, imageUrl];
}
