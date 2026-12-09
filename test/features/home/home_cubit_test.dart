import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/home/domain/entities/home_content.dart';
import 'package:matjary/features/home/domain/usecases/get_home_content.dart';
import 'package:matjary/features/home/presentation/cubit/home_cubit.dart';
import 'package:matjary/features/home/presentation/cubit/home_state.dart';

import '../../helpers/fake_catalog_repository.dart';

void main() {
  const content = HomeContent(
    categories: [FakeCatalogRepository.sampleCategory],
    featuredProducts: [
      FakeCatalogRepository.sampleFeatured,
      FakeCatalogRepository.sampleSecondFeatured,
    ],
    newArrivals: [FakeCatalogRepository.sampleNewArrival],
  );

  HomeCubit buildCubit(FakeCatalogRepository repository) {
    return HomeCubit(GetHomeContent(repository));
  }

  group('HomeCubit', () {
    blocTest<HomeCubit, HomeState>(
      'loads categories, featured and new arrivals together',
      build: () => buildCubit(FakeCatalogRepository.withContent()),
      act: (cubit) => cubit.load(),
      expect: () => [
        const HomeState(),
        const HomeState(status: HomeStatus.loaded, content: content),
      ],
    );

    blocTest<HomeCubit, HomeState>(
      'an empty catalog is the empty state, not an error',
      build: () => buildCubit(FakeCatalogRepository()),
      act: (cubit) => cubit.load(),
      expect: () => [
        const HomeState(),
        const HomeState(
          status: HomeStatus.empty,
          content: HomeContent(
            categories: [],
            featuredProducts: [],
            newArrivals: [],
          ),
        ),
      ],
    );

    blocTest<HomeCubit, HomeState>(
      'without configuration the home reports the failure',
      build: () => buildCubit(FakeCatalogRepository(configured: false)),
      act: (cubit) => cubit.load(),
      expect: () => [
        const HomeState(),
        const HomeState(
          status: HomeStatus.error,
          failure: ConfigurationFailure(),
        ),
      ],
    );

    blocTest<HomeCubit, HomeState>(
      'a failed refresh keeps the loaded content on screen',
      build: () => buildCubit(
        FakeCatalogRepository.withContent()..failure = const NetworkFailure(),
      ),
      seed: () => const HomeState(status: HomeStatus.loaded, content: content),
      act: (cubit) => cubit.load(refresh: true),
      expect: () => [
        const HomeState(
          status: HomeStatus.loaded,
          content: content,
          isRefreshing: true,
        ),
        const HomeState(
          status: HomeStatus.loaded,
          content: content,
          failure: NetworkFailure(),
        ),
      ],
    );
  });
}
