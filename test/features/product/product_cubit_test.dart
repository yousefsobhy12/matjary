import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/product/presentation/cubit/product_cubit.dart';
import 'package:matjary/features/product/presentation/cubit/product_state.dart';

import '../../helpers/fake_catalog_repository.dart';
import '../../helpers/fake_product_repository.dart';

void main() {
  group('ProductCubit', () {
    late FakeProductRepository productRepository;
    late FakeCatalogRepository catalogRepository;

    setUp(() {
      productRepository = FakeProductRepository();
      // Same category as the sample product, plus itself: similar
      // must exclude the product and keep the rest.
      catalogRepository = FakeCatalogRepository.withContent();
    });

    ProductCubit buildCubit() =>
        ProductCubit(productRepository, catalogRepository, 'prod-1');

    blocTest<ProductCubit, ProductState>(
      'loads details, selects first available variant, lists similar',
      build: buildCubit,
      act: (cubit) => cubit.load(),
      expect: () => [
        const ProductState(),
        isA<ProductState>()
            .having((state) => state.status, 'status', ProductStatus.loaded)
            .having((state) => state.details?.slug, 'slug', 'man-plaid-shirt')
            .having(
              (state) => state.selectedVariant?.sku,
              'selectedVariant',
              'MAT-010-M',
            )
            .having(
              (state) => state.similarProducts.map((p) => p.id).toList(),
              'similar',
              ['prod-3', 'prod-2'],
            ),
      ],
    );

    blocTest<ProductCubit, ProductState>(
      'selecting a variant updates the selection; sold-out is refused',
      build: buildCubit,
      act: (cubit) async {
        await cubit.load();
        final variants = cubit.state.details!.variants;
        cubit
          ..selectVariant(variants.last)
          ..selectVariant(variants.first);
      },
      skip: 2,
      expect: () => [
        isA<ProductState>().having(
          (state) => state.selectedVariant?.sku,
          'selectedVariant',
          'MAT-010-XL',
        ),
      ],
    );

    blocTest<ProductCubit, ProductState>(
      'a failure lands in the error state',
      setUp: () => productRepository.failure = const NotFoundFailure(),
      build: buildCubit,
      act: (cubit) => cubit.load(),
      expect: () => [
        const ProductState(),
        const ProductState(
          status: ProductStatus.error,
          failure: NotFoundFailure(),
        ),
      ],
    );

    blocTest<ProductCubit, ProductState>(
      'without configuration the error is the configuration failure',
      setUp: () => productRepository = FakeProductRepository(configured: false),
      build: buildCubit,
      act: (cubit) => cubit.load(),
      expect: () => [
        const ProductState(),
        const ProductState(
          status: ProductStatus.error,
          failure: ConfigurationFailure(),
        ),
      ],
    );

    blocTest<ProductCubit, ProductState>(
      'similar products failing does not hide the product',
      setUp: () => catalogRepository.failure = const NetworkFailure(),
      build: buildCubit,
      act: (cubit) => cubit.load(),
      skip: 1,
      expect: () => [
        isA<ProductState>()
            .having((state) => state.status, 'status', ProductStatus.loaded)
            .having((state) => state.similarProducts, 'similar', isEmpty),
      ],
    );
  });
}
