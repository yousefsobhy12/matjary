import 'package:fpdart/fpdart.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:matjary/features/home/domain/entities/home_content.dart';

/// Loads the home sections together.
///
/// The three queries run in parallel and the home screen gets one
/// result: either the full content or the first failure, which the
/// UI shows with a retry. Partial content (say, categories without
/// products because one query failed) would look like a broken
/// store, so it is not rendered.
class GetHomeContent {
  const new(this._catalogRepository);

  final CatalogRepository _catalogRepository;

  Future<Either<Failure, HomeContent>> call() async {
    final (categories, featured, newArrivals) = await (
      _catalogRepository.fetchCategories(),
      _catalogRepository.fetchFeaturedProducts(),
      _catalogRepository.fetchNewArrivals(),
    ).wait;

    return categories.flatMap(
      (categoryList) => featured.flatMap(
        (featuredList) => newArrivals.map(
          (newArrivalList) => HomeContent(
            categories: categoryList,
            featuredProducts: featuredList,
            newArrivals: newArrivalList,
          ),
        ),
      ),
    );
  }
}
