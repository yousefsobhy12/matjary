import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matjary/core/errors/failure.dart';
import 'package:matjary/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:matjary/features/cart/domain/entities/cart.dart';
import 'package:matjary/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:matjary/features/cart/presentation/cubit/cart_state.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_cart_repository.dart';

void main() {
  group('CartCubit', () {
    late FakeAuthRepository authRepository;
    late AuthCubit authCubit;
    late FakeCartRepository cartRepository;
    late CartCubit cubit;

    Future<void> setUpSignedIn({
      List<CartLine>? lines,
    }) async {
      authRepository = FakeAuthRepository();
      authCubit = AuthCubit(authRepository);
      await authRepository.signIn(
        email: FakeAuthRepository.demoUser.email,
        password: 'demo',
      );
      cartRepository = FakeCartRepository(lines: lines);
      cubit = CartCubit(cartRepository, authCubit);
    }

    tearDown(() async {
      await cubit.close();
      await authCubit.close();
    });

    test('starts loading and loads the lines on load()', () async {
      await setUpSignedIn(
        lines: [
          FakeCartRepository.sampleLine,
          FakeCartRepository.sampleSecondLine,
        ],
      );

      await cubit.load();

      expect(cubit.state.status, CartStatus.loaded);
      expect(cubit.state.lines, hasLength(2));
      expect(cubit.state.totals.subtotal, 119000);
      expect(cubit.state.totalQuantity, 3);
    });

    test('an empty cart is empty, not an error', () async {
      await setUpSignedIn(lines: const []);

      await cubit.load();

      expect(cubit.state.status, CartStatus.empty);
      expect(cubit.state.totals.total, 0);
    });

    test('a load failure is an error with a retryable state', () async {
      await setUpSignedIn();
      cartRepository.failure = const ServerFailure();

      await cubit.load();

      expect(cubit.state.status, CartStatus.error);
      expect(cubit.state.failure, const ServerFailure());
    });

    test('an unconfigured backend reports a configuration failure', () async {
      authRepository = FakeAuthRepository();
      authCubit = AuthCubit(authRepository);
      await authRepository.signIn(
        email: FakeAuthRepository.demoUser.email,
        password: 'demo',
      );
      cartRepository = FakeCartRepository(configured: false);
      cubit = CartCubit(cartRepository, authCubit);

      await cubit.load();

      expect(cubit.state.status, CartStatus.error);
      expect(cubit.state.failure, const ConfigurationFailure());
    });

    blocTest<CartCubit, CartState>(
      'add grows the cart and the badge count',
      setUp: () async {
        await setUpSignedIn(lines: [FakeCartRepository.sampleLine]);
      },
      build: () => cubit,
      act: (cubit) async {
        await cubit.load();
        await cubit.add('prod-3');
      },
      verify: (_) {
        expect(cubit.state.lines, hasLength(2));
        expect(cubit.state.totalQuantity, 2);
        expect(cartRepository.addCalls, 1);
      },
    );

    test('add stops at the stock on screen', () async {
      await setUpSignedIn(
        lines: [
          FakeCartRepository.sampleLine.copyWith(
            quantity: FakeCartRepository.sampleLine.maxStock,
          ),
        ],
      );
      await cubit.load();

      final failure = await cubit.add('prod-1');

      expect(failure, const StockLimitFailure());
      expect(cartRepository.addCalls, 0);
    });

    test('updateQuantity clamps to stock and reports the limit', () async {
      await setUpSignedIn(lines: [FakeCartRepository.sampleLine]);
      await cubit.load();

      final failure = await cubit.updateQuantity('line-1', 999);

      expect(failure, const StockLimitFailure());
      expect(cubit.state.lines.first.quantity, 18);
      expect(cartRepository.lastUpdatedQuantity, 18);
    });

    test('remove drops the line at once and restores it on failure',
        () async {
      await setUpSignedIn(
        lines: [
          FakeCartRepository.sampleLine,
          FakeCartRepository.sampleSecondLine,
        ],
      );
      await cubit.load();
      cartRepository.failure = const ServerFailure();

      final failure = await cubit.remove('line-1');

      expect(failure, const ServerFailure());
      expect(cubit.state.lines, hasLength(2));
      expect(cubit.state.lines.first.id, 'line-1');
    });

    test('applyPromo applies a valid code and shows its discount',
        () async {
      await setUpSignedIn(lines: [FakeCartRepository.sampleLine]);
      await cubit.load();

      await cubit.applyPromo('welcome10');

      expect(cubit.state.promo?.isValid, isTrue);
      expect(cubit.state.promo?.code, 'WELCOME10');
      expect(cubit.state.totals.discountAmount, 200);
      expect(cubit.state.totals.total, 54800);
      expect(cubit.state.promoError, isFalse);
    });

    test('applyPromo flags an invalid code and clears any promo',
        () async {
      await setUpSignedIn(lines: [FakeCartRepository.sampleLine]);
      await cubit.load();
      await cubit.applyPromo('WELCOME10');
      expect(cubit.state.promo, isNotNull);

      await cubit.applyPromo('NOPE');

      expect(cubit.state.promo, isNull);
      expect(cubit.state.promoError, isTrue);
      expect(cubit.state.totals.discountAmount, 0);
    });

    test('removing lines re-validates the promo and drops it below '
        'its minimum', () async {
      await setUpSignedIn(
        lines: [
          // SAVE100 needs a 1,000 subtotal; the second line alone
          // is 64,000, so remove the first line only and keep it
          // valid — then remove the second and watch it drop.
          FakeCartRepository.sampleLine,
          FakeCartRepository.sampleSecondLine,
        ],
      );
      await cubit.load();
      await cubit.applyPromo('SAVE100');
      expect(cubit.state.promo?.isValid, isTrue);

      // Drop the cart to a single cheap line by removing both
      // sample lines and adding nothing back: the fake's
      // validatePromo then sees a 0 subtotal and invalidates.
      await cubit.remove('line-1');
      await cubit.remove('line-2');

      expect(cubit.state.promo, isNull);
      expect(cubit.state.promoError, isTrue);
    });

    test('signing out clears the cart', () async {
      await setUpSignedIn(lines: [FakeCartRepository.sampleLine]);
      await cubit.load();
      expect(cubit.state.lines, hasLength(1));

      await authRepository.signOut();
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.status, CartStatus.loading);
      expect(cubit.state.lines, isEmpty);
      expect(cubit.state.totalQuantity, 0);
    });

    test('a guest load reports a session-expired failure', () async {
      authRepository = FakeAuthRepository();
      authCubit = AuthCubit(authRepository);
      cartRepository = FakeCartRepository();
      cubit = CartCubit(cartRepository, authCubit);

      await cubit.load();

      expect(cubit.state.status, CartStatus.error);
      expect(cubit.state.failure, const SessionExpiredFailure());
    });
  });
}
