import 'package:flutter_test/flutter_test.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:matjary/features/wishlist/presentation/cubit/wishlist_cubit.dart';
import 'package:matjary/features/wishlist/presentation/cubit/wishlist_state.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_wishlist_repository.dart';

void main() {
  late FakeAuthRepository authRepository;
  late AuthCubit authCubit;
  late FakeWishlistRepository wishlistRepository;
  late WishlistCubit cubit;

  Future<void> pumpEvents() async {
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
  }

  setUp(() async {
    authRepository = FakeAuthRepository();
    authCubit = AuthCubit(authRepository);
    await authRepository.signIn(
      email: FakeAuthRepository.demoUser.email,
      password: 'demo-password',
    );
    await pumpEvents();
    wishlistRepository = FakeWishlistRepository(
      savedProducts: const [
        FakeWishlistRepository.sampleSaved,
        FakeWishlistRepository.sampleSecondSaved,
      ],
    );
    cubit = WishlistCubit(wishlistRepository, authCubit);
    await pumpEvents();
  });

  tearDown(() async {
    await cubit.close();
    await authCubit.close();
  });

  test('loads the saved ids when the session is already signed in', () async {
    await pumpEvents();

    expect(cubit.state.savedIds, {'prod-1', 'prod-3'});
    expect(cubit.state.products, isEmpty);
  });

  test('load shows the saved products, newest first', () async {
    await cubit.load();

    expect(cubit.state.status, WishlistStatus.loaded);
    expect(
      cubit.state.products.map((product) => product.id),
      ['prod-1', 'prod-3'],
    );
    expect(cubit.state.savedIds, {'prod-1', 'prod-3'});
  });

  test('load reports an empty wishlist as its own state', () async {
    wishlistRepository.savedProducts = const [];

    await cubit.load();

    expect(cubit.state.status, WishlistStatus.empty);
    expect(cubit.state.products, isEmpty);
  });

  test('load failure becomes the error state', () async {
    wishlistRepository.failure = const ServerFailure();

    await cubit.load();

    expect(cubit.state.status, WishlistStatus.error);
    expect(cubit.state.failure, const ServerFailure());
  });

  test('toggle saves a product and fills its heart at once', () async {
    await cubit.load();

    final failure = await cubit.toggle('prod-2');

    expect(failure, isNull);
    expect(cubit.state.isSaved('prod-2'), isTrue);
    expect(wishlistRepository.lastAddedId, 'prod-2');
    expect(wishlistRepository.addCalls, 1);
  });

  test('a save refreshes the tab list without another load call', () async {
    wishlistRepository.savedProducts = const [];
    await cubit.load();
    expect(cubit.state.status, WishlistStatus.empty);

    final failure = await cubit.toggle('prod-1');

    expect(failure, isNull);
    // The refresh runs after the write; wait for it to land.
    await pumpEvents();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await pumpEvents();

    expect(cubit.state.status, WishlistStatus.loaded);
    expect(
      cubit.state.products.map((product) => product.id),
      contains('prod-1'),
    );
  });

  test('toggle removes a product and drops its card at once', () async {
    await cubit.load();

    final failure = await cubit.toggle('prod-1');

    expect(failure, isNull);
    expect(cubit.state.isSaved('prod-1'), isFalse);
    expect(cubit.state.products.map((product) => product.id), ['prod-3']);
    expect(wishlistRepository.lastRemovedId, 'prod-1');
  });

  test('removing the last product empties the list', () async {
    wishlistRepository.savedProducts = const [
      FakeWishlistRepository.sampleSaved,
    ];
    await cubit.load();

    await cubit.toggle('prod-1');

    expect(cubit.state.status, WishlistStatus.empty);
    expect(cubit.state.products, isEmpty);
  });

  test('a failed toggle rolls the heart back and reports it', () async {
    await cubit.load();
    wishlistRepository.failure = const NetworkFailure();

    final failure = await cubit.toggle('prod-2');

    expect(failure, const NetworkFailure());
    expect(cubit.state.isSaved('prod-2'), isFalse);
  });

  test('a failed remove brings the card back', () async {
    await cubit.load();
    wishlistRepository.failure = const NetworkFailure();

    final failure = await cubit.toggle('prod-1');

    expect(failure, const NetworkFailure());
    await pumpEvents();
    expect(cubit.state.isSaved('prod-1'), isTrue);
    expect(cubit.state.products.map((product) => product.id), [
      'prod-1',
      'prod-3',
    ]);
  });

  test('signing out clears the saved state', () async {
    await cubit.load();
    expect(cubit.state.products, isNotEmpty);

    await authCubit.signOut();
    await pumpEvents();

    expect(cubit.state.status, WishlistStatus.loading);
    expect(cubit.state.products, isEmpty);
    expect(cubit.state.savedIds, isEmpty);
  });
}
